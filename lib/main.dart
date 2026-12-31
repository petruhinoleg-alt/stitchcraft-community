import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data' show Uint8List;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute, LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image/image.dart' as im;
import 'package:sqflite/sqflite.dart';

import 'identity.dart';
import 'pattern.dart' as sc;
import 'render.dart';
import 'stitch_mark.dart';

String tr(BuildContext context, String en, String ru) =>
    Localizations.localeOf(context).languageCode == 'ru' ? ru : en;

void notice(BuildContext c, String text) {
  if (!c.mounted) return;
  ScaffoldMessenger.of(c)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(text)));
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final item in {'Manrope':'OFL.txt','ChartAStitch':'Floss.txt'}.entries) {
      yield LicenseEntryWithLineBreaks([item.key],await rootBundle.loadString('assets/${item.value}'));
    }
  });
  runApp(const StitchApp());
}

class StitchApp extends StatelessWidget {
  const StitchApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: Identity.name,
    debugShowCheckedModeBanner: false,
    supportedLocales: const [Locale('en'),Locale('ru')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3:true, fontFamily:'Manrope',
      colorScheme:ColorScheme.fromSeed(seedColor:Identity.primary).copyWith(
        primary:Identity.primary,secondary:Identity.secondary,surface:const Color(0xfffaf6ee),
        primaryContainer:const Color(0xfff8e1d7),onSurface:const Color(0xff302624)),
    ),
    home:const Library(),
  );
}

typedef Job = ({Uint8List bytes, String catalog, String brand, int width, int limit, int count, int turns, bool smooth});
sc.Pattern convertPhoto(Job job) {
  final decoder=im.findDecoderForData(job.bytes);
  if(decoder==null) throw const FormatException();
  if(decoder is! im.JpegDecoder && decoder is! im.PngDecoder) throw const FormatException();
  final info=decoder.startDecode(job.bytes);
  if(info==null || info.width*info.height>16000000 || info.width<1 || info.height<1) {
    throw const FormatException();
  }
  final raw=decoder.decodeFrame(0);
  if(raw==null) throw const FormatException();
  final frame=sc.Frame(turns:job.turns).apply(
    im.bakeOrientation(raw).convert(format:im.Format.uint8,numChannels:4));
  final h=(job.width*frame.height/frame.width).round();
  if (h<1 || h>500) throw const FormatException();
  final threads=sc.readThreads(job.catalog).where((t)=>t.maker==job.brand).toList();
  return sc.generate(frame,job.width,h,job.count,threads,job.limit,smooth:job.smooth);
}

class Library extends StatefulWidget {
  const Library({super.key});
  @override
  State<Library> createState()=>_LibraryState();
}

class _LibraryState extends State<Library> {
  Database? db;
  bool busy=true;
  List<Map<String,Object?>> rows=[];
  @override
  void initState() {
    super.initState();
    load();
  }
  Future<void> load() async {
    try {
      final path=await getDatabasesPath();
      final source=db??=await openDatabase('$path/stitchcraft_community.db',version:1,
        onCreate:(d,v)=>d.execute('CREATE TABLE charts(id INTEGER PRIMARY KEY, title TEXT NOT NULL, stamp INTEGER NOT NULL, data TEXT NOT NULL)'));
      final saved=await source.query('charts',columns:['id','title','stamp'],orderBy:'stamp DESC');
      if(mounted) setState((){rows=saved;busy=false;});
    } catch(_){
      if(mounted) setState((){db=null;busy=false;});
    }
  }
  Future<void> edit(sc.Pattern p, String name, [int? id]) async {
    final source=db!;
    final data=jsonEncode(p.pack(thumbnail:false));
    final key=id??await source.insert('charts',{'title':name,'stamp':DateTime.now().millisecondsSinceEpoch,'data':data});
    if(!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>Editor(p,name,source,key)));
    await load();
  }
  Future<void> run(Future<void> Function() task) async {
    if(busy) return;
    setState(()=>busy=true);
    try { await task(); } catch(_){
      if(mounted) notice(context,tr(context,'Could not open this file. Try a smaller JPEG or PNG, or a Community backup.','Не удалось открыть файл. Выбери JPEG или PNG поменьше либо копию проекта Community.'));
    } finally { if(mounted) setState(()=>busy=false); }
  }
  Future<void> choose(bool backup) async {
    final pick=await FilePicker.pickFiles(type:FileType.custom,
      allowedExtensions:backup?['json']:['jpg','jpeg','png'],withData:true);
    if(pick==null || !mounted) return;
    final bytes=pick.files.single.bytes;
    if(bytes==null || bytes.length>(backup?2000000:25000000)) throw const FormatException();
    final name=pick.files.single.name.replaceFirst(RegExp(r'\.[^.]+$'),'');
    if(backup){
      final p=sc.Pattern.read(jsonDecode(utf8.decode(bytes)));
      if(p.threads.length>48) throw const FormatException();
      await edit(p,name);
    }else{
      final p=await Navigator.of(context).push<sc.Pattern>(
        MaterialPageRoute(builder:(_)=>Setup(bytes)));
      if(p!=null && mounted) await edit(p,name);
    }
  }
  @override
  Widget build(BuildContext c){
    String t(String en,String ru)=>tr(c,en,ru);
    return Scaffold(
      appBar:AppBar(title:const Text('StitchCraft'),leading:const Center(child:StitchMark()),
        actions:[IconButton(icon:const Icon(Icons.info_outline),tooltip:t('About','О приложении'),
          onPressed:()=>showAboutDialog(context:c,applicationName:Identity.name,
            applicationIcon:const StitchMark(),children:[Text(t('Patterns stay on this device. Export a JSON backup before removing the app.','Схемы хранятся на устройстве. Перед удалением приложения сохрани резервную копию JSON.'))]))]),
      body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:680),
        child:ListView(padding:const EdgeInsets.fromLTRB(20,12,20,36),children:[
          Text(t('Cross-stitch studio','Мастерская вышивки'),style:Theme.of(c).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800)),
          const SizedBox(height:14),
          if(busy) const LinearProgressIndicator(),
          if(!busy && db==null) FilledButton(onPressed:load,child:Text(t('Retry opening library','Повторить открытие библиотеки'))),
          if(db!=null)...[
            FilledButton.icon(onPressed:busy?null:()=>run(()=>choose(false)),icon:const Icon(Icons.add_photo_alternate_outlined),label:Text(t('Make a chart from a photo','Создать схему по фото'))),
            const SizedBox(height:16),
            Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:busy?null:()=>run(()async{
              final demo=sc.Pattern.read(jsonDecode(await rootBundle.loadString('assets/irises.json')));
              await edit(demo,t('Irises','Ирисы'));
            }),child:Column(children:[
              Image.asset('assets/irises.jpg',height:150,width:double.infinity,fit:BoxFit.cover),
              ListTile(title:Text(t('Try Irises','Открыть «Ирисы»')),subtitle:Text(t('90 × 60 · 28 colors','90 × 60 · 28 цветов')),trailing:const Icon(Icons.arrow_forward)),
            ]))),
            const SizedBox(height:18),
            Text(t('My charts','Мои схемы'),style:Theme.of(c).textTheme.titleLarge),
            for(final row in rows) ListTile(contentPadding:EdgeInsets.zero,
              title:Text(row['title'] as String,maxLines:1,overflow:TextOverflow.ellipsis),
              subtitle:Text(MaterialLocalizations.of(c).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(row['stamp'] as int))),
              leading:const Icon(Icons.grid_on_outlined),trailing:const Icon(Icons.chevron_right),
              onTap:busy?null:()=>run(()async{
                final item=(await db!.query('charts',where:'id=?',whereArgs:[row['id']])).single;
                await edit(sc.Pattern.read(jsonDecode(item['data'] as String)),row['title'] as String,row['id'] as int);
              })),
            TextButton.icon(onPressed:busy?null:()=>run(()=>choose(true)),icon:const Icon(Icons.restore),
              label:Text(t('Import a Community backup','Импорт копии Community'))),
          ]
        ])))));
  }
}

class Setup extends StatefulWidget {
  final Uint8List bytes;
  const Setup(this.bytes,{super.key});
  @override
  State<Setup> createState()=>_SetupState();
}
class _SetupState extends State<Setup> {
  int width=90, limit=24, ct=14, turns=0;
  bool smooth=true,busy=false;
  String brand='DMC';
  Future<void> create() async {
    setState(()=>busy=true);
    try {
      final job=(bytes:widget.bytes,catalog:await rootBundle.loadString('assets/floss.json'),
        brand:brand,width:width,limit:limit,count:ct,turns:turns,smooth:smooth);
      final result=await compute(convertPhoto,job);
      if(mounted) Navigator.of(context).pop(result);
    } catch(_){
      if(mounted) notice(context,tr(context,'Try a smaller photo or a narrower chart.','Уменьши фото или ширину схемы.'));
    } finally { if(mounted) setState(()=>busy=false); }
  }
  @override
  Widget build(BuildContext c) {
    String t(String en,String ru)=>tr(c,en,ru);
    return Scaffold(appBar:AppBar(title:Text(t('New pattern','Новая схема'))),
      body:SafeArea(child:AbsorbPointer(absorbing:busy,child:ListView(padding:const EdgeInsets.all(20),children:[
        SizedBox(height:180,child:RotatedBox(quarterTurns:turns,child:Image.memory(widget.bytes,cacheWidth:720,fit:BoxFit.contain,
          errorBuilder:(_,e,s)=>const Icon(Icons.broken_image)))),
        IconButton(onPressed:()=>setState(()=>turns=(turns+1)%4),tooltip:t('Rotate','Повернуть'),icon:const Icon(Icons.rotate_right)),
        Text(t('Width · $width stitches','Ширина · $width крестиков')),
        Slider(min:20,max:240,divisions:44,value:width.toDouble(),onChanged:(v)=>setState(()=>width=v.round())),
        Text(t('Color limit · $limit','Лимит цветов · $limit')),
        Slider(min:2,max:48,divisions:46,value:limit.toDouble(),onChanged:(v)=>setState(()=>limit=v.round())),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          DropdownButton<String>(value:brand,items:[for(final v in ['DMC','Anchor'])DropdownMenuItem(value:v,child:Text(v))],
            onChanged:(v)=>setState(()=>brand=v!)),
          DropdownButton<int>(value:ct,items:[for(final v in sc.counts)DropdownMenuItem(value:v,child:Text('Aida $v'))],
            onChanged:(v)=>setState(()=>ct=v!)),
        ]),
        SwitchListTile(contentPadding:EdgeInsets.zero,value:smooth,title:Text(t('Reduce isolated stitches','Убрать одиночные крестики')),onChanged:(v)=>setState(()=>smooth=v)),
        if(busy) const LinearProgressIndicator() else FilledButton(onPressed:create,child:Text(t('Create pattern','Создать схему'))),
      ]))));
  }
}

enum Tool { mark, paint, fill, erase }

class Editor extends StatefulWidget {
  final sc.Pattern initial;
  final String name;
  final Database db;
  final int id;
  const Editor(this.initial,this.name,this.db,this.id,{super.key});
  @override
  State<Editor> createState()=>_EditorState();
}

class _EditorState extends State<Editor> {
  late sc.Pattern chart=widget.initial;
  final past=<sc.Pattern>[], future=<sc.Pattern>[];
  int chosen=1;
  bool symbols=true, exporting=false, failed=false;
  Tool tool=Tool.mark;
  Future<void> queue=Future<void>.value();
  final view=TransformationController();

  @override
  void dispose(){
    view.dispose();
    super.dispose();
  }

  void save(){
    final snapshot=chart.copy(), db=widget.db, id=widget.id;
    queue=queue.then((_)async{
      try {
        final data=jsonEncode(snapshot.pack(thumbnail:false));
        final updated=await db.update('charts',{
          'data':data,'stamp':DateTime.now().millisecondsSinceEpoch,
        },where:'id=?',whereArgs:[id]);
        if(updated!=1) throw StateError('Missing chart');
        if(mounted && failed) setState(()=>failed=false);
      } catch(_){
        if(mounted) setState(()=>failed=true);
      }
    });
  }

  void change(int i){
    if(closing) return;
    if(tool==Tool.mark && chart.cells[i]==0) return;
    if(tool!=Tool.mark && chart.cells[i]==(tool==Tool.erase?0:chosen)) return;
    setState((){
      if(past.length>=25) past.removeAt(0);
      past.add(chart.copy());
      future.clear();
      switch(tool){
        case Tool.mark: chart.done[i]=1-chart.done[i]; break;
        case Tool.paint: chart.change(i,chosen); break;
        case Tool.fill: chart.flood(i,chosen); break;
        case Tool.erase: chart.change(i,0); break;
      }
    });
    save();
  }

  void history(List<sc.Pattern> from,List<sc.Pattern> to){
    if(closing) return;
    setState((){to.add(chart); chart=from.removeLast();});
    save();
  }

  Future<void> export(String ext) async {
    setState(()=>exporting=true);
    try {
      final p=chart.copy();
      final Uint8List bytes;
      switch(ext){
        case 'pdf': bytes=await chartPdf(p,await rootBundle.load('assets/Regular.ttf')); break;
        case 'svg': bytes=svg(p); break;
        case 'csv': bytes=materials(p); break;
        case 'png': bytes=p.preview(); break;
        default: bytes=Uint8List.fromList(utf8.encode(jsonEncode(p.pack())));
      }
      await FilePicker.saveFile(fileName:'StitchCraft-${widget.id}.$ext',bytes:bytes);
    } catch(_){
      if(mounted) notice(context,tr(context,'Could not export.','Не удалось сохранить файл.'));
    } finally { if(mounted) setState(()=>exporting=false); }
  }

  bool closing=false;
  Future<void> close()async{
    if(closing || exporting) return;
    closing=true;
    while(true) {
      final current=queue;
      await current;
      if(identical(current,queue)) break;
    }
    closing=false;
    if(!mounted) return;
    if(failed){
      notice(context,tr(context,'Save failed. Retry before leaving.','Ошибка записи. Повтори сохранение перед выходом.'));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext c) {
    String t(String en,String ru)=>tr(c,en,ru);
    final totals=chart.distribution(),remaining=chart.distribution(true);
    final total=chart.cells.length-totals.first,done=chart.done.fold<int>(0,(n,v)=>n+v);
    final tools=<Tool,(IconData,String)>{
      Tool.mark:(Icons.done,t('Mark','Отметить')),
      Tool.paint:(Icons.edit,t('Draw','Карандаш')),
      Tool.fill:(Icons.format_color_fill,t('Fill','Заливка')),
      Tool.erase:(Icons.backspace_outlined,t('Erase','Стереть')),
    };
    return PopScope<Object?>(canPop:false,onPopInvokedWithResult:(didPop,result){if(!didPop) close();},
      child:Scaffold(
        appBar:AppBar(leading:BackButton(onPressed:close),title:Text(widget.name,overflow:TextOverflow.ellipsis),
          actions:[
            IconButton(tooltip:t('Undo','Отмена'),icon:const Icon(Icons.undo),onPressed:past.isEmpty?null:()=>history(past,future)),
            IconButton(tooltip:t('Redo','Повтор'),icon:const Icon(Icons.redo),onPressed:future.isEmpty?null:()=>history(future,past)),
            PopupMenuButton<String>(icon:const Icon(Icons.ios_share),enabled:!exporting,
              tooltip:t('Export','Экспорт'),onSelected:export,itemBuilder:(_)=>[
                for(final entry in {
                  'pdf':t('PDF · chart and key','PDF · схема и легенда'),
                  'png':t('PNG · preview','PNG · миниатюра'),
                  'svg':t('SVG · symbols','SVG · символы'),
                  'csv':t('CSV · thread list','CSV · список ниток'),
                  'json':t('JSON · backup','JSON · копия с прогрессом')
                }.entries) PopupMenuItem(value:entry.key,child:Text(entry.value)),
              ]),
          ]),
        body:SafeArea(child:Column(children:[
          if(exporting)const LinearProgressIndicator(),
          if(failed) TextButton(onPressed:save,child:Text(t('Retry saving','Повторить сохранение'))),
          Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Row(children:[
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('$done / $total   ·   ${chart.w} × ${chart.h}   ·   Aida ${chart.ct}'),
              const SizedBox(height:5),
              LinearProgressIndicator(value:total==0?0:done/total,color:Identity.secondary),
            ])),
            IconButton(onPressed:()=>setState(()=>symbols=!symbols),icon:Icon(symbols?Icons.grid_on:Icons.grid_off),tooltip:t('Symbols','Символы')),
            IconButton(onPressed:()=>view.value=Matrix4.identity(),icon:const Icon(Icons.fit_screen),tooltip:t('Fit','Вписать')),
          ])),
          Expanded(child:LayoutBuilder(builder:(_,box){
            final step=math.min(box.maxWidth/chart.w,box.maxHeight/chart.h);
            return InteractiveViewer(
              transformationController:view,
              minScale:1,maxScale:math.max(15.0,40/step),
              child:Center(child:GestureDetector(
                behavior:HitTestBehavior.opaque,
                onTapUp:(tap){
                  final x=(tap.localPosition.dx/step).floor(), y=(tap.localPosition.dy/step).floor();
                  if(x>=0 && y>=0 && x<chart.w && y<chart.h) change(y*chart.w+x);
                },
                child:ColoredBox(color:Colors.white,child:CustomPaint(
                  size:Size(step*chart.w,step*chart.h),painter:ChartPainter(chart,symbols),
                )),
              )),
            );
          })),
          SizedBox(height:62,child:ListView.separated(
            scrollDirection:Axis.horizontal,padding:const EdgeInsets.fromLTRB(12,9,12,5),
            itemCount:chart.threads.length,separatorBuilder:(_,i)=>const SizedBox(width:8),
            itemBuilder:(_,i){
              final thread=chart.threads[i];
              return ChoiceChip(showCheckmark:false,selected:chosen==i+1,
                avatar:ColoredBox(color:Color(thread.rgb|0xff000000),
                  child:CustomPaint(size:const Size.square(24),painter:ThreadMark(i,thread.rgb))),
                label:Text('${thread.code}  ${remaining[i+1]}/${totals[i+1]}'),
                onSelected:(_)=>setState((){chosen=i+1;if(tool==Tool.erase)tool=Tool.paint;}));
            })),
          Text('${chart.threads[chosen-1].id}   ${chart.threads[chosen-1].name}',maxLines:1,overflow:TextOverflow.ellipsis),
          SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
            for(final e in tools.entries) IconButton(isSelected:tool==e.key,tooltip:e.value.$2,
              onPressed:()=>setState(()=>tool=e.key),icon:Icon(e.value.$1),
              style:tool==e.key?IconButton.styleFrom(backgroundColor:const Color(0xfff8e1d7)):null),
            const SizedBox(width:6),Text(tools[tool]!.$2),const SizedBox(width:10),
          ])),
        ]))));
  }
}
