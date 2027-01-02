# StitchCraft Community

Преврати фотографию в схему вышивки крестиком, подбери нитки и отмечай готовые стежки. Генератор и редактор работают на устройстве без регистрации и подключения к серверу.

[![Скачать APK · Для Android](download-ru.svg)](https://github.com/petruhinoleg-alt/stitchcraft-community/releases/latest/download/StitchCraft-Community.apk)

[Прямая ссылка на APK](https://github.com/petruhinoleg-alt/stitchcraft-community/releases/latest/download/StitchCraft-Community.apk) · [Описание выпуска](https://github.com/petruhinoleg-alt/stitchcraft-community/releases/latest) · [SHA-256](https://github.com/petruhinoleg-alt/stitchcraft-community/releases/latest/download/SHA256SUMS.txt)

**Android 7.0 и новее.** Открой скачанный APK на телефоне или планшете. Для обновления установи новую версию поверх предыдущей. Перед удалением приложения сохрани схемы в JSON.

[English](README.md) · [Проверки сборки](https://github.com/petruhinoleg-alt/stitchcraft-community/actions/workflows/check.yml) · [Сообщить об ошибке](https://github.com/petruhinoleg-alt/stitchcraft-community/issues)

[Выпуски на GitHub](https://github.com/petruhinoleg-alt/stitchcraft-community/releases) · [Что изменилось](CHANGELOG.md) · [Безопасность](SECURITY.md)

![Пример вышивки «Ирисы»](assets/stitched.jpg)

«Ирисы» · 90 × 60 клеток · 28 цветов · 5 400 крестиков. [Исходное изображение](assets/irises.jpg) · [Схема для импорта](assets/irises.json)

## Первая схема

1. Нажми «Открыть „Ирисы“», чтобы попробовать редактор. Для своей работы выбери «Создать схему по фото» и открой JPEG или PNG до 16 мегапикселей и 25 МБ.
2. Задай ширину от 20 до 240 крестиков, выбери от 2 до 48 цветов, палитру DMC или Anchor и каунт канвы. Приложение сохранит пропорции снимка. Максимальная высота составляет 500 рядов.
3. Раздвинь два пальца для увеличения. В режиме «Отметить» коснись клетки, чтобы отметить готовый крестик. Второе касание снимет отметку. Для правок выбери цвет и инструмент «Карандаш», «Заливка» или «Стереть».
4. Открой работу в разделе «Мои схемы», чтобы продолжить. Перед удалением приложения сохрани резервную копию JSON. При импорте копии приложение создаст отдельную работу.

## Экспорт

| Формат | Что сохраняется |
| --- | --- |
| PDF | Схема на листах А4, условные обозначения и оценка расхода ниток |
| SVG | Масштабируемая сетка с символами |
| CSV | Коды ниток, общее и оставшееся количество крестиков, примерный метраж |
| PNG | Цветная миниатюра, один пиксель на крестик |
| JSON | Схема Community с цветами и отметками для повторного импорта |

Подбор цвета и расход ниток приблизительны. Перед покупкой сравни оттенки с образцами. Соответствия палитры Anchor ориентировочные.

В [описании формата JSON](FORMAT.md) есть пример схемы из четырёх клеток и код на Python для проверки «Ирисов» без установки Flutter.

## Сборка

StitchCraft Community — открытая версия с собственным интерфейсом. Она использует генератор на Dart, отрисовку символов, палитру и демонстрационные материалы StitchCraft. Коммерческие функции PRO и покупки остаются в отдельной версии. Готовый APK для Android доступен по кнопке в начале страницы.

Установи [Flutter 3.50.4](https://docs.flutter.dev/get-started/install) с Dart 3.14.4 или новее и Python 3.10+. Для Android нужны Android SDK и эмулятор или телефон. Для iOS требуется macOS с Xcode. Проверь окружение командой `flutter doctor`.

В PowerShell на Windows выполни команды по порядку.

```powershell
git clone https://github.com/petruhinoleg-alt/stitchcraft-community.git
cd stitchcraft-community
py -3 prepare.py
flutter pub get
flutter test
flutter run
```

В macOS и Linux используй `python3 prepare.py`. Скрипт создаёт недостающие каталоги платформ из шаблона Flutter. При повторном запуске он также проверяет совместимость модуля выбора файлов с Gradle. Для Community используется отдельный идентификатор приложения. Изменения в сгенерированных каталогах не отслеживаются Git.

Для тестовой сборки Android выполни `flutter build apk --debug`. Результат появится в `build/app/outputs/flutter-apk/app-debug.apk`. Сборку iOS нужно проверять отдельно на macOS. [Выпуск подписанных APK](RELEASING.md) выполняется в GitHub Actions.

## Код и данные

- [Генератор](lib/pattern.dart) корректирует ориентацию, уменьшает изображение с учётом прозрачности и подбирает цвета в пространстве OKLab.
- [Отрисовка](lib/render.dart) отвечает за условные обозначения на экране, в PDF и SVG. [Приложение](lib/main.dart) включает интерфейс на русском и английском языках и локальную библиотеку SQLite.
- [Тесты](test/pattern_test.dart) проверяют палитры, пустые клетки, прогресс, экспорт и разбиение схемы на страницы.

Схемы сохраняются локально. Исходная фотография в экспорт не включается, но её сюжет может быть узнаваем по схеме. Если выбрать облачную папку в системном диалоге, файл попадёт в соответствующий сервис.

## Авторство и лицензия

Код Community распространяется по [лицензии MIT](LICENSE). У сторонних материалов свои условия.

- Палитры © 2026 [ChartAStitch](https://chartastitch.com/dmc-color-chart), адаптация в JSON по лицензии [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). [Источник и изменения](assets/Floss.txt).
- Manrope © The Manrope Project Authors, [SIL Open Font License 1.1](assets/OFL.txt).
- Винсент ван Гог, [«Ирисы», 1890](https://www.metmuseum.org/art/collection/search/436528), Метрополитен-музей, Open Access (CC0). По картине созданы схема и иллюстрация вышивки.
- DMC и Anchor принадлежат соответствующим правообладателям. Проект не связан с производителями ниток.

[Как помочь проекту](CONTRIBUTING.md). Не прикрепляй личные фотографии и резервные копии к публичным сообщениям.
