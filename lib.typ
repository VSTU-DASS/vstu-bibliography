/// Библиография по ГОСТ Р 7.0.100-2018.
///
/// citegeist разбирает `.bib` в структурированный словарь (поля, разобранные
/// имена авторов) - он единственный источник данных для построения
/// описания.
/// citrus работает с отдельным, независимым CSL-JSON-представлением
/// тех же ключей и отвечает только за механику цитирования: `@key -> [N]`,
/// порядок цитирования, перекрёстные ссылки.
/// Мост между этими двумя моделями - в `bridge.typ`.
///
/// Использование:
/// ```typ
/// #show: vstu-bibliography-init(read("sources.bib"))
/// ...
/// #vstu-bibliography()
/// ```

#import "@preview/citegeist:0.3.1": load-bibliography
#import "@preview/citrus:0.2.1": csl-bibliography, init-csl-json
#import "bridge.typ"
#import "render.typ"

/// CSL-стиль используется только citation engine'ом (citrus).
/// Библиографическое описание из CSL в финальный список не попадает.
#let _default-csl = "vstu-numeric.csl"

/// RAW-база библиографии: `entry_key -> запись citegeist`
/// (поля + разобранные имена + тип, восстановленный `bridge.scan-entry-types()`).
#let _raw-bibliography = state("vstu-bibliography/raw", (:))

/// Подключает источники к документу.
///
/// Читает `.bib`, восстанавливает типы записей, которые citegeist не распознал,
/// и готовит данные для рендера описаний и для citrus.
///
/// - bib-source (str): содержимое `.bib`-файла, например `read("sources.bib")`.
/// - csl-source (str): CSL-стиль только для механики цитирования.
///   По умолчанию `_default-csl`.
/// - bib-source-name (str | none): имя файла для понятных ошибок парсера.
/// - on-duplicate (str): `"error"`, `"keep-first"` или `"keep-last"`.
/// -> function
#let vstu-bibliography-init(
  bib-source,
  csl-source: read(_default-csl),
  bib-source-name: none,
  on-duplicate: "error",
) = doc => {
  let raw-bib = load-bibliography(
    bib-source,
    source: bib-source-name,
    on-duplicate: on-duplicate,
    sentence-case-titles: false,
  )
  let raw-bib = bridge.restore-unknown-types(raw-bib, bridge.scan-entry-types(bib-source))

  _raw-bibliography.update(raw-bib)

  init-csl-json.with(
    json.encode(bridge.citation-dataset(raw-bib), pretty: false),
    csl-source,
  )(doc)
}

/// Выводит список использованных источников.
///
/// -> content
#let vstu-bibliography() = {
  csl-bibliography(
    title: none,
    full-control: entries => {
      let raw-bib = _raw-bibliography.get()

      enum(
        ..entries.map(citation-entry => {
          let raw-entry = raw-bib.at(citation-entry.key)
          [#render.entry(raw-entry)#citation-entry.ref-label]
        }),
      )
    },
  )
}
