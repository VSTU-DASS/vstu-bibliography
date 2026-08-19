/// Мост между RAW BibTeX-моделью (citegeist) и технической CSL-JSON-моделью (citrus).
///
/// citegeist понимает только типы из спецификации BibLaTeX - всё остальное
/// (например, тип "standard" из мира Zotero/CSL) необратимо схлопывается в
/// "unknown", теряя исходную строку типа. Чтобы `.bib` мог использовать
/// такие типы буквально, тип восстанавливается отдельным разбором исходного
/// текста `.bib`.
///
/// citrus, в свою очередь, не понимает RAW-модель citegeist - ему нужен
/// свой формат, CSL-JSON. Для него строится отдельный минимальный набор:
/// только id и валидный type-заглушка, без реальных полей источника -
/// ГОСТ-классификация должна жить в одном месте, а не быть размазана
/// по двум системам.

/// Сканирует исходный текст `.bib` и достаёт настоящий тип каждой записи
/// напрямую из `@type{key, ...}`, в обход citegeist/biblatex.
///
/// -> dictionary Отображение `entry_key -> lowercase(type)`.
#let scan-entry-types(bib-source) = {
  let types = (:)
  for m in bib-source.matches(regex("(?i)@([a-z]+)\s*\{\s*([^,\s}]+)\s*,")) {
    let (entry-type, key) = m.captures
    types.insert(key, lower(entry-type))
  }
  types
}

/// Восстанавливает исходный BibTeX-тип для записей, которые citegeist не
/// смог распознать (`entry_type == "unknown"`). Типы, которые citegeist
/// распознал и нормализовал сам (например, синонимы `conference` /
/// `inproceedings`), не трогает - его классификация в этом случае полезнее
/// буквальной строки из `.bib`.
///
/// -> dictionary
#let restore-unknown-types(raw-bib, real-types) = {
  let patched = (:)
  for (key, entry) in raw-bib.pairs() {
    let restored-type = real-types.at(key, default: none)
    patched.insert(
      key,
      if entry.entry_type == "unknown" and restored-type != none {
        (..entry, entry_type: restored-type)
      } else {
        entry
      },
    )
  }
  patched
}

// Строит одну CSL-JSON-запись для citrus. Исходный BibTeX-тип сюда
// намеренно не переносится - citrus нужен только id и валидный CSL type.
#let _citation-item(key, entry) = {
  let fields = entry.at("fields", default: (:))
  (
    id: key,
    type: "document",
    title: fields.at("title", default: key),
  )
}

/// Преобразует RAW-библиографию в плоский CSL-JSON массив
/// `(id: ..., type: ..., title: ...)` для citrus.
///
/// -> array
#let citation-dataset(raw-bibliography) = {
  raw-bibliography.pairs().map(((key, entry)) => _citation-item(key, entry))
}
