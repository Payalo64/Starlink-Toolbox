class UserGuide {
  static List<(String,String)> sections({required bool uk, required bool android}) => uk ? [
    ('Імпорт','На вкладці «Інструменти» обери «Імпорт JSON», «Вставити JSON» або «Синтетичне демо». Максимальний розмір файлу — 5 МіБ.'),
    ('Порівняння','Імпортуй перший файл, у розділі «Порівняти звіти» зафіксуй базу. Повернись до «Інструменти» та імпортуй другий файл. Різниця — поточний звіт мінус базовий.'),
    ('Історія','У розділі «Переглянути історію» натисни «Зберегти звіт». Зберігаються до 30 записів із трьома структурними лічильниками.'),
    ('Експорт',android?'Розділ «Технічний звіт»: технічний TXT і PDF; окремо структурні JSON, TXT, PDF. Розділ історії: CSV. Обирай локальну папку.':'Розділ «Технічний звіт»: технічний TXT; окремо структурні JSON і TXT. Розділ історії: CSV. PDF поки лише на Android.'),
    ('Самоперевірка','Опції → Самоперевірка модулів → Запустити перевірку. Синтетичні дані та тимчасова база не змінюють історію.'),
    ('Обмеження','Це офлайн-перегляд полів діагностичних файлів та структури JSON, а не діагностика обладнання чи підключення до термінала. Однакові лічильники не означають однакові файли.'),
    ('Конфіденційність','Не імпортуй чутливі файли для тестування. SQLite не має окремого шифрування. Експорт та буфер обміну можуть бути доступні іншим програмам.'),
  ] : [
    ('Import','On Tools, choose Import JSON, Paste JSON or Synthetic demo. Maximum file size is 5 MiB.'),
    ('Compare','Import the first file, then set the baseline in Compare reports. Return to Tools and import the second file. Differences are current minus baseline.'),
    ('History','In View history, select Save report. Up to 30 records with three structural counts are stored.'),
    ('Export',android?'Reports: maintenance TXT and PDF; separate structure JSON, TXT, PDF. History: CSV. Choose a local folder.':'Reports: maintenance TXT; separate structure JSON and TXT. History: CSV. PDF is Android-only.'),
    ('Self-check','Settings → Module self-check → Run self-check. Synthetic data and temporary database do not change history.'),
    ('Limitations','Offline diagnostic file viewer and JSON structure analysis, not equipment diagnosis or terminal connectivity. Matching counts do not imply identical files.'),
    ('Privacy','Do not import sensitive files for testing. SQLite is not separately encrypted. Exports and clipboard may be accessible to other apps.'),
  ];
}
