# Анализ потоков данных (DFA)

## Цепочки Def-Use

- **Переменная:** `user_id`
  - Def: строка 1 (параметр функции)
  - Use: строки 6, 8 (вызовы `get_balance`, `update_balance`)
- **Переменная:** `amount`
  - Def: строка 1 (параметр функции)
  - Use: строки 4, 7 (условие `amount > 0`, расчёт `new_balance`)
- **Переменная:** `db_connection`
  - Def: строка 1 (параметр функции)
  - Use: не используется
- **Переменная:** `log_entry`
  - Def: строка 2 (`log_entry = "Start processing"`)
  - Use: не используется (значение перезаписывается)
  - Def: строка 10 (`log_entry = "Transaction finished with status: " + status`)
  - Use: строка 13 (`file.write(log_entry)`)
- **Переменная:** `status`
  - Def: строка 5 (`status = "approved"`, только при `amount > 0`)
  - Use: строка 10 (конкатенация строки)
  - Use: строка 15 (`return status`)
- **Переменная:** `balance`
  - Def: строка 6 (`balance = get_balance(user_id)`)
  - Use: строка 7 (`new_balance = balance - amount`)
- **Переменная:** `new_balance`
  - Def: строка 7 (`new_balance = balance - amount`)
  - Use: строка 8 (`update_balance(user_id, new_balance)`)
- **Переменная:** `file`
  - Def: строка 12 (`file = open("audit_log.txt", "w")`)
  - Use: строка 13 (`file.write(log_entry)`)

## Выявленные дефекты

1. **Использование неинициализированной переменной:** на строке 10 (`"Transaction finished with status: " + status`) при `amount <= 0` ветка `if` не выполняется, `status` не определена — возникнет `UnboundLocalError`.
2. **Мёртвое присваивание (Dead Store):** на строке 2 `log_entry = "Start processing"` нигде не читается и перезаписывается на строке 10.
3. **Утечка ресурса (Resource Leak):** файл открывается на строке 12 (`open(...)`), но `file.close()` не вызывается (нет `with open(...)`).
