// Демонстрация на синтетическом наборе источников (references.bib),
// покрывающем все схемы описания и граничные случаи полей.
//
// Сборка: make example / make watch (см. Makefile рядом).

#import "../lib.typ": vstu-bibliography, vstu-bibliography-init

#set page(width: 18cm, height: auto, margin: 1.5cm)
#set text(lang: "ru", size: 11pt)

#show: vstu-bibliography-init(read("references.bib"))

#heading[Проверка всех веток рендеринга]

Книга, 1 автор, все поля заполнены: @bookOneAuthorFull.
Книга, 2 автора, без необязательных полей: @bookTwoAuthorsMinimal.
Книга, 3 автора: @bookThreeAuthors.
Книга, ровно 4 автора: @bookFourAuthors.
Книга, 5 авторов: @bookFiveAuthors.
Книга, 6 авторов: @bookSixAuthors.
Книга, автор-организация: @bookOrgAuthor.
Книга без авторов: @bookNoAuthor.

Статья, 1 автор, volume + issue + диапазон страниц + URL: @articleOneAuthorFull.
Статья, 3 автора, только volume: @articleThreeAuthorsVolumeOnly.
Статья, 4 автора, только issue, одна страница: @articleFourAuthorsIssueOnly.
Статья, 5+ авторов, без журнала: @articleFiveAuthorsNoJournal.

Материалы конференции, "слипшиеся" инициалы в скобках: @inproceedingsBracedInitials.
Материалы конференции, eventtitle + location: @inproceedingsEventtitle.
Материалы конференции, контейнер из publisher: @inproceedingsPublisherAsContainer.

Отчёт с pagetotal: @reportPagetotal.
Отчёт с диапазоном страниц: @reportPagesRange.
Отчёт с одним числом в pages (трактуется как общий объём): @reportPagesSingleAsTotal.
Отчёт без institution/location: @reportMinimal.

Веб-страница, автор-организация: @onlineOrgAuthorWithDate.
Веб-страница без автора: @onlineNoAuthorNoDate.
Веб-страница, автор-физлицо + организация: @onlinePersonAndOrg.

Стандарт с обозначением: @standardWithNumber.
Стандарт без обозначения: @standardWithoutNumber.

Источник без выделенной схемы (misc без mark, откат на книгу): @miscFallback.

Многотомное издание целиком: @bookMultivolumeWhole.
Отдельный том многотомного издания: @bookMultivolumeTome.
Книга из ЭБС с серией: @bookSeriesAndEbs.

Глава из книги с редактором: @incollectionWithEditor.

Диссертация: @thesisDissertation.
Автореферат диссертации: @thesisAutoref.

Патент: @patentPaper.

Правовой акт с URL: @legislationOnline.
Правовой акт, опубликованный в официальном издании: @legislationPublished.

#pagebreak()
#heading(numbering: none)[Список использованных источников]
#vstu-bibliography()
