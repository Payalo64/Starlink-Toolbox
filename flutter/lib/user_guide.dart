class UserGuide {
  static List<(String,String)> sections({required bool uk, required bool android}) => uk ? [
    ('Імпорт','На вкладці «Огляд» обери «Імпорт JSON» або «Синтетичне демо». Максимальний розмір файлу — 5 МіБ.'),
    ('Порівняння','Імпортуй перший файл, на вкладці «Порівняння» зафіксуй базу. Повернись на «Огляд» та імпортуй другий файл. Різниця — поточний звіт мінус базовий.'),
    ('Історія','На вкладці «Історія» натисни «Зберегти звіт». Зберігаються до 30 записів із трьома структурними лічильниками. Нові синтетичні звіти не зберігаються.'),
    ('Експорт',android?'Вкладка «Звіти»: JSON, TXT, PDF. Вкладка «Історія»: CSV. Обирай локальну папку.':'Вкладка «Звіти»: JSON і TXT. Вкладка «Історія»: CSV. PDF поки лише на Android.'),
    ('Самоперевірка','Опції → Самоперевірка модулів → Запустити перевірку. Синтетичні дані та тимчасова база не змінюють історію.'),
    ('Обмеження','Це офлайн-аналіз структури JSON, а не діагностика обладнання чи підключення до термінала. Однакові лічильники не означають однакові файли.'),
    ('Конфіденційність','Не імпортуй чутливі файли для тестування. SQLite не має окремого шифрування. Експорт та буфер обміну можуть бути доступні іншим програмам.'),
  ] : [
    ('Import','On Overview, choose Import JSON or Synthetic demo. Maximum file size is 5 MiB.'),
    ('Compare','Import the first file, then set the baseline on Compare. Return to Overview and import the second file. Differences are current minus baseline.'),
    ('History','On History, select Save report. Up to 30 records with three structural counts are stored. New synthetic reports are not saved.'),
    ('Export',android?'Reports: JSON, TXT, PDF. History: CSV. Choose a local folder.':'Reports: JSON and TXT. History: CSV. PDF is Android-only.'),
    ('Self-check','Settings → Module self-check → Run self-check. Synthetic data and temporary database do not change history.'),
    ('Limitations','Offline JSON structure analysis, not equipment diagnosis or terminal connectivity. Matching counts do not imply identical files.'),
    ('Privacy','Do not import sensitive files for testing. SQLite is not separately encrypted. Exports and clipboard may be accessible to other apps.'),
  ];
}
