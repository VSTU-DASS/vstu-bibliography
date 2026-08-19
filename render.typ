/// Схемы библиографического описания по ГОСТ Р 7.0.100-2018, по одной
/// функции на тип источника. Каждая схема возвращает готовую строку
/// описания (без завершающей точки); `entry()` определяет тип записи,
/// вызывает нужную схему и завершает результат точкой.

#import "utils.typ": (
  access-mode-text, authors-of, authors-slash, describe-authorship, edition-text, format-access-date, isbn-text,
  join-areas, pages-or-total-text, pages-text, pagetotal-text, publisher-year, series-text, terminate, url-of,
  volumes-text, year-of,
)

/// Книга: "Фамилия, И. О. Заглавие / авторы. – Издание. – Место :
/// Издательство, год. – Объём. – (Серия). – ISBN. – URL. – Режим доступа: ...".
///
/// Многотомник целиком (задан только `volumes`) получает в заглавии суффикс
/// "в N т.", объём выводится как "N т.". Отдельный том (задан `volume`)
/// строит заглавие из `maintitle` + "Т. <volume>. <title>", объём - обычный
/// `pagetotal` тома.
#let book(e) = {
  let f = e.fields
  let title = f.at("title", default: "")
  let maintitle = f.at("maintitle", default: none)
  let volume = f.at("volume", default: none)
  let volumes = f.at("volumes", default: none)

  let full-title = if volume != none {
    let base = if maintitle != none { maintitle } else { title }
    let vol-suffix = if volumes != none { " : в " + volumes + " т." } else { "" }
    let tome = "Т. " + volume + if maintitle != none { ". " + title } else { "" }
    base + vol-suffix + " " + tome
  } else if volumes != none {
    title + " : в " + volumes + " т."
  } else {
    title
  }

  let head = describe-authorship(authors-of(e), full-title)
  let volume-count = if volume == none { volumes-text(volumes) } else { none }

  join-areas(
    head,
    edition-text(f.at("edition", default: none)),
    publisher-year(f),
    if volume-count != none { volume-count } else {
      pagetotal-text(f.at("pagetotal", default: none))
    },
    series-text(f),
    isbn-text(f),
    url-of(f),
    access-mode-text(f),
  )
}

/// Материалы конференции:
/// "Заглавие / авторы // Сборник. – Место, год. – Страницы. – URL".
/// Название сборника - первое заполненное поле среди:
/// `eventtitle`, `booktitle`, `publisher`.
#let inproceedings(e) = {
  let f = e.fields
  let head = describe-authorship(authors-of(e), f.at("title", default: ""))
  let event = f.at(
    "eventtitle",
    default: f.at(
      "booktitle",
      default: f.at(
        "publisher",
        default: none,
      ),
    ),
  )
  let description = if event != none { head + " // " + event } else { head }
  let loc-year = {
    let loc = f.at("location", default: none)
    let yr = year-of(f.at("date", default: none))
    let pieces = (loc, yr).filter(x => x != none)
    if pieces.len() > 0 { pieces.join(", ") } else { none }
  }
  join-areas(
    description,
    loc-year,
    pages-text(f.at("pages", default: none)),
    url-of(f),
  )
}

/// Статья из журнала:
/// "Заглавие / авторы // Журнал. – Год. – Т. X, № Y. – Страницы. – URL".
#let article(e) = {
  let f = e.fields
  let head = describe-authorship(authors-of(e), f.at("title", default: ""))
  let journal = f.at("journaltitle", default: none)
  let description = if journal != none { head + " // " + journal } else {
    head
  }
  let vol-issue = {
    let vol = f.at("volume", default: none)
    let num = f.at("number", default: none)
    let pieces = ()
    if vol != none { pieces.push("Т. " + vol) }
    if num != none { pieces.push("№ " + num) }
    if pieces.len() > 0 { pieces.join(", ") } else { none }
  }
  join-areas(
    description,
    year-of(f.at("date", default: none)),
    vol-issue,
    pages-text(f.at("pages", default: none)),
    url-of(f),
  )
}

/// Отчёт или техническая документация организации:
/// "Заглавие / авторы. – Место : Организация, год. – Объём. – URL".
/// Объём - `pagetotal`, если задан, иначе `pages` (диапазон или общее число страниц).
#let report(e) = {
  let f = e.fields
  let head = describe-authorship(authors-of(e), f.at("title", default: ""))
  let loc = f.at("location", default: none)
  let inst = f.at("institution", default: none)
  let yr = year-of(f.at("date", default: none))
  let lp = (loc, inst).filter(x => x != none and x != "")
  let lp-str = if lp.len() > 0 { lp.join(" : ") } else { none }
  let pieces = (lp-str, yr).filter(x => x != none)
  let pub-year = if pieces.len() > 0 { pieces.join(", ") } else { none }
  join-areas(
    head,
    pub-year,
    pagetotal-text(f.at("pagetotal", default: none)),
    pages-or-total-text(f.at("pages", default: none)),
    url-of(f),
  )
}

/// Веб-страница:
/// "Заглавие / автор // Сайт. – Год. – URL (дата обращения: дд.мм.гггг)".
#let online(e) = {
  let f = e.fields
  let head = describe-authorship(authors-of(e), f.at("title", default: ""))
  let site = f.at("organization", default: none)
  let description = if site != none { head + " // " + site } else { head }
  join-areas(
    description,
    year-of(f.at("date", default: none)),
    url-of(f),
  )
}

/// Стандарт (ГОСТ, ISO/IEC, IEEE Std и т. п.):
/// "Обозначение. Заглавие. – Место : Разработчик, год. – Объём. – URL".
#let standard(e) = {
  let f = e.fields
  let number = f.at("number", default: none)
  let title = f.at("title", default: "")
  let head = if number != none { number + ". " + title } else { title }
  join-areas(
    head,
    publisher-year(f),
    pagetotal-text(f.at("pagetotal", default: none)),
    url-of(f),
  )
}

/// Глава из книги:
/// "Фамилия, И. О. Заглавие главы / авторы // Заглавие книги /
/// под ред. И. О. Фамилии. – Место : Издательство, год. – Страницы".
/// Сведения о редакторе (после "//") - только если поле `editor` задано.
#let incollection(e) = {
  let f = e.fields
  let head = describe-authorship(authors-of(e), f.at("title", default: ""))
  let book-title = f.at("booktitle", default: none)
  let editor-resp = authors-slash(e.parsed_names.at("editor", default: ()))
  let container = if book-title == none {
    none
  } else if editor-resp != none {
    book-title + " / под ред. " + editor-resp
  } else {
    book-title
  }
  let description = if container != none { head + " // " + container } else {
    head
  }
  join-areas(
    description,
    publisher-year(f),
    pages-text(f.at("pages", default: none)),
    url-of(f),
  )
}

/// Диссертация или автореферат:
/// "Фамилия, И. О. Заглавие : <type> : <specialty> / И. О. Фамилия ; организация. – Место, год. – Объём".
/// Поле `type` содержит готовую формулировку ("дис. ... канд. техн. наук" или
/// "автореф. дис. ..."), поэтому диссертация и автореферат используют одну
/// схему. `specialty` (шифр специальности) необязателен.
#let thesis(e) = {
  let f = e.fields
  let title-full = (
    f.at("title", default: ""),
    f.at("type", default: none),
    f.at("specialty", default: none),
  ).filter(x => x != none and x != "").join(" : ")
  let head = describe-authorship(authors-of(e), title-full)
  let inst = f.at("institution", default: none)
  let head-with-org = if inst != none { head + " ; " + inst } else { head }
  let loc-year = (
    f.at("location", default: none),
    year-of(f.at("date", default: none)),
  ).filter(x => x != none)
  join-areas(
    head-with-org,
    if loc-year.len() > 0 { loc-year.join(", ") } else { none },
    pagetotal-text(f.at("pagetotal", default: none)),
  )
}

/// Патент:
/// "Пат. <number> <country>, МПК <ipc>. Заглавие : <applicationnumber> :
/// заявл. дд.мм.гггг : опубл. дд.мм.гггг / авторы ; <holder>. – Объём. – URL".
/// Заглавие здесь никогда не начинается с фамилии автора - сведения
/// об ответственности всегда идут после него.
#let patent(e) = {
  let f = e.fields
  let num-country = (
    f.at("number", default: none),
    f.at("country", default: none),
  ).filter(x => x != none and x != "").join(" ")
  let prefix = (
    if num-country != "" { "Пат. " + num-country } else { none },
    if f.at("ipc", default: none) != none { "МПК " + f.at("ipc") } else {
      none
    },
  ).filter(x => x != none).join(", ")

  let title = f.at("title", default: "")
  let head-title = if prefix != "" { prefix + ". " + title } else { title }

  let details = (
    f.at("applicationnumber", default: none),
    {
      let filed = format-access-date(f.at("filed", default: none))
      if filed != none { "заявл. " + filed } else { none }
    },
    {
      let published = format-access-date(f.at("date", default: none))
      if published != none { "опубл. " + published } else { none }
    },
  ).filter(x => x != none)
  let title-full = if details.len() > 0 {
    head-title + " : " + details.join(" : ")
  } else {
    head-title
  }

  let resp = authors-slash(authors-of(e))
  let head = if resp != none { title-full + " / " + resp } else { title-full }
  let holder = f.at("holder", default: none)
  let head-with-holder = if holder != none { head + " ; " + holder } else {
    head
  }

  join-areas(
    head-with-holder,
    pagetotal-text(f.at("pagetotal", default: none)),
    url-of(f),
  )
}

/// Правовой акт, две ветки:
/// с URL -  "Название : <doctype> от дд.мм.гггг № <number> (ред. от дд.мм.гггг). – URL: ...";
/// опубликованный в издании (поле `journaltitle` задано) -
/// "Название : <doctype> от дд.мм.гггг № <number> // <journaltitle>. – Год. – № <issue>. – Ст. <articleno>".
#let legislation(e) = {
  let f = e.fields
  let act-desc = (
    f.at("doctype", default: none),
    {
      let signed = format-access-date(f.at("date", default: none))
      if signed != none { "от " + signed } else { none }
    },
    {
      let number = f.at("number", default: none)
      if number != none { "№ " + number } else { none }
    },
  ).filter(x => x != none).join(" ")
  let head = if act-desc != "" {
    f.at("title", default: "") + " : " + act-desc
  } else {
    f.at("title", default: "")
  }
  let revdate = format-access-date(f.at("revisiondate", default: none))
  let head = if revdate != none { head + " (ред. от " + revdate + ")" } else {
    head
  }

  let journal = f.at("journaltitle", default: none)
  if journal != none {
    join-areas(
      head + " // " + journal,
      year-of(f.at("date", default: none)),
      {
        let issue = f.at("issue", default: none)
        if issue != none { "№ " + issue } else { none }
      },
      {
        let articleno = f.at("articleno", default: none)
        if articleno != none { "Ст. " + articleno } else { none }
      },
    )
  } else {
    join-areas(head, url-of(f))
  }
}

/// Определяет тип источника и вызывает соответствующую схему выше,
/// незнакомые типы откатываются на книгу.
#let entry(e) = {
  let entry-type = e.entry_type
  let body = if entry-type == "standard" {
    standard(e)
  } else if entry-type == "book" {
    book(e)
  } else if entry-type == "inproceedings" or entry-type == "conference" {
    inproceedings(e)
  } else if entry-type == "article" {
    article(e)
  } else if entry-type == "report" or entry-type == "techreport" {
    report(e)
  } else if entry-type == "online" {
    online(e)
  } else if entry-type == "incollection" {
    incollection(e)
  } else if entry-type == "thesis" or entry-type == "mastersthesis" or entry-type == "phdthesis" {
    thesis(e)
  } else if entry-type == "patent" {
    patent(e)
  } else if entry-type == "legislation" {
    legislation(e)
  } else {
    book(e)
  }
  terminate(body)
}
