/// Утилиты форматирования данных источников по ГОСТ Р 7.0.100-2018.

// ============================================================================
// Форматтеры значений - принимают уже готовое значение поля (строку, дату)
// и превращают его в готовую область библиографического описания по
// правилу ГОСТ. Ничего не знают об именах полей BibTeX или структуре
// записи источника.
// ============================================================================

// Год из строки даты BibLaTeX: "2023" -> "2023", "2023-06" -> "2023",
// "2023-06-05/2023-06-08" -> "2023". Возвращает none, если строка не
// начинается с четырёх цифр или не задана.
#let year-of(date-str) = {
  if date-str == none { return none }
  let m = date-str.match(regex("^\d{4}"))
  if m == none { none } else { m.text }
}

// Дата в формате ISO 8601 (гггг-мм-дд) в формат дд.мм.гггг: "2026-05-11" ->
// "11.05.2026". Строки без трёх компонентов возвращает без изменений.
#let format-access-date(date-str) = {
  if date-str == none { return none }
  let parts = date-str.split("-")
  if parts.len() < 3 { return date-str }
  parts.at(2) + "." + parts.at(1) + "." + parts.at(0)
}

// Страница/диапазон страниц в виде "С. <значение>":
// "257–279" -> "С. 257–279", "270" -> "С. 270".
#let pages-text(pages-str) = {
  if pages-str == none { return none }
  "С. " + pages-str
}

// Страница/диапазон страниц с эвристикой по формату значения: строка с
// дефисом или тире трактуется как диапазон ("110–112" -> "С. 110–112"),
// иначе - как общее количество страниц ("57" -> "57 с.").
#let pages-or-total-text(pages-str) = {
  if pages-str == none { return none }
  if pages-str.contains("–") or pages-str.contains("-") {
    "С. " + pages-str
  } else {
    pages-str + " с."
  }
}

// Общее количество страниц в виде "<значение> с.": "896" -> "896 с.".
#let pagetotal-text(pagetotal-str) = {
  if pagetotal-str == none { return none }
  pagetotal-str + " с."
}

// Общее количество томов многотомника в виде "<значение> т.": "2" -> "2 т.".
#let volumes-text(volumes-str) = {
  if volumes-str == none { return none }
  volumes-str + " т."
}

// Номер издания в виде "<значение>-е изд.": "2" -> "2-е изд.".
#let edition-text(edition-str) = {
  if edition-str == none { return none }
  edition-str + "-е изд."
}

// Имя/отчество -> инициалы: "Иван Иванович" -> "И. И.". Делит строку по
// пробелам и дефисам (важно для записей вида "S. -M."), пустой или
// отсутствующий given даёт "" - это и используется как признак
// организации-автора (нет given - нет инициалов).
#let initials(given) = {
  if given == none or given == "" { return "" }
  given.split(regex("[\s\-]+")).filter(p => p != "").map(p => p.first() + ".").join(" ")
}

// name: (family: str, given: str, prefix: str, suffix: str) из parsed-names
// citrus/citegeist.

// "И. О. Фамилия" - форма имени для перечисления в сведениях об
// ответственности (после "/"). При пустом given (организация) отдаёт
// family без инициалов.
#let name-inline(name) = {
  let given = name.at("given", default: "")
  if given == "" {
    name.family
  } else {
    initials(given) + " " + name.family
  }
}

// "Фамилия, И. О." - форма имени для заголовка описания (только 1-3
// автора). При пустом given (организация) отдаёт family без инициалов.
#let name-heading(name) = {
  let given = name.at("given", default: "")
  if given == "" {
    name.family
  } else {
    name.family + ", " + initials(given)
  }
}

// URL с опциональной датой обращения: "URL: <url>" либо
// "URL: <url> (дата обращения: дд.мм.гггг)", если задан `accessed`
// (в формате ISO 8601, форматируется через `format-access-date`).
// Возвращает none, если `url` не задан.
#let url-text(url, accessed: none) = {
  if url == none { return none }
  if accessed == none {
    "URL: " + url
  } else {
    "URL: " + url + " (дата обращения: " + format-access-date(accessed) + ")"
  }
}

// Добавляет точку в конец строки, если её там ещё нет. Не даёт получиться
// двойной точке, когда строка уже завершается сокращением вида "изд.",
// "с." или "Inc.".
#let terminate(s) = {
  if s == none { return none }
  if s.ends-with(".") { s } else { s + "." }
}

// Присоединяет `next` к `acc` через предписанный разделитель областей
// описания ". – ", не дублируя точку, если `acc` уже завершается точкой.
#let area-join(acc, next) = {
  if acc.ends-with(".") { acc + " – " + next } else { acc + ". – " + next }
}

// Склеивает произвольное число областей описания через `area-join`,
// пропуская значения `none` и пустые строки. Возвращает пустую строку,
// если все аргументы пусты.
#let join-areas(..parts) = {
  let items = parts.pos().filter(p => p != none and p != "")
  if items.len() == 0 { return "" }
  items.slice(1).fold(items.first(), area-join)
}

// ============================================================================
// Хелперы уровня записи - читают fields/parsed-names целиком и сами решают,
// из каких полей .bib собрать область описания (например, откуда взять
// место/издательство/год). В отличие от форматтеров выше, эти функции
// знают конкретные имена полей BibTeX.
// ============================================================================

// Список авторов записи из parsed_names (ключ citegeist - snake_case):
// массив словарей (family: ..., given: ...). Возвращает пустой массив, а
// не none, если поле author отсутствует.
#let authors-of(e) = e.parsed_names.at("author", default: ())

// Сведения об ответственности "И. О. Фамилия, И. О. Фамилия [и др.]" из
// списка авторов записи. 1-4 автора - перечисляются все; 5 и более -
// первые три и " [и др.]" (без запятой перед скобкой). none, если список пуст.
#let authors-slash(names) = {
  if names == none or names.len() == 0 { return none }
  if names.len() >= 5 {
    names.slice(0, 3).map(name-inline).join(", ") + " [и др.]"
  } else {
    names.map(name-inline).join(", ")
  }
}

// Заголовок описания (фамилия первого автора) - используется, только
// если авторов от 1 до 3; при 4 и более авторах возвращает none, так как
// по ГОСТ описание должно начинаться с заглавия.
#let heading-author(names) = {
  if names == none or names.len() == 0 or names.len() > 3 { return none }
  name-heading(names.first())
}

// Заголовок + сведения об ответственности: 1-3 автора - "Фамилия, И. О.
// Заглавие / И. О. Фамилия, ..."; 4 и более - "Заглавие / И. О. Фамилия,
// И. О. Фамилия, ... [и др.]"; без авторов - только заглавие.
#let describe-authorship(names, title) = {
  let authors = if names == none { () } else { names }
  let title-part = if authors.len() >= 1 and authors.len() <= 3 {
    name-heading(authors.first()) + " " + title
  } else {
    title
  }
  let resp = if authors.len() > 0 { authors-slash(authors) } else { none }
  if resp != none {
    title-part + " / " + resp
  } else {
    title-part
  }
}

// Область выходных данных "Место : Издательство, год" из полей location,
// publisher и date. Место и издательство разделяются двоеточием, год -
// запятой; при отсутствии одного из полей соответствующая часть и
// разделитель опускаются. Возвращает none, если ни одно из полей не
// задано.
#let publisher-year(f) = {
  let location = f.at("location", default: none)
  let publisher = f.at("publisher", default: none)
  let year = year-of(f.at("date", default: none))
  let lp = (location, publisher).filter(x => x != none and x != "")
  let lp-str = if lp.len() > 0 { lp.join(" : ") } else { none }
  let pieces = (lp-str, year).filter(x => x != none)
  if pieces.len() > 0 { pieces.join(", ") } else { none }
}

// Область ISBN в виде "ISBN <значение>" из поля isbn. Возвращает none,
// если поле не задано.
#let isbn-text(f) = {
  let isbn = f.at("isbn", default: none)
  if isbn == none { none } else { "ISBN " + isbn }
}

// Область серии в круглых скобках из поля series: "Библиотека студента" ->
// "(Библиотека студента)". Возвращает none, если поле не задано.
#let series-text(f) = {
  let series = f.at("series", default: none)
  if series == none { none } else { "(" + series + ")" }
}

// Область режима доступа для источников из ЭБС, требующих авторизации -
// строится из поля note (в нём указывается только название ЭБС, например
// "ЭБС «Лань»"): "ЭБС «Лань»" -> "Режим доступа: ЭБС «Лань», для авториз.
// пользователей". Возвращает none, если поле не задано.
#let access-mode-text(f) = {
  let note = f.at("note", default: none)
  if note == none { none } else {
    "Режим доступа: " + note + ", для авториз. пользователей"
  }
}

// Область URL с датой обращения из полей url и urldate (см. `url-text`).
// Возвращает none, если url не задан, даже при заполненном urldate.
#let url-of(f) = url-text(
  f.at("url", default: none),
  accessed: f.at("urldate", default: none),
)
