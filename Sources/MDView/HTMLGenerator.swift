import Foundation
import Markdown

struct HTMLGenerator: MarkupWalker {
    var result = ""
    var fileDirectory = ""
    private var isInTableHead = false
    private var isInCheckboxListItem = false

    static func generateHTML(from markdown: String, fileDirectory: String) -> String {
        let document = Document(parsing: markdown)
        var generator = HTMLGenerator(fileDirectory: fileDirectory)
        generator.visit(document)
        return generator.result
    }

    // MARK: - Block containers

    mutating func visitDocument(_ document: Document) {
        descendInto(document)
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) {
        result += "<blockquote>\n"
        descendInto(blockQuote)
        result += "</blockquote>\n"
    }

    mutating func visitOrderedList(_ orderedList: OrderedList) {
        let start = orderedList.startIndex
        if start != 1 {
            result += "<ol start=\"\(start)\">\n"
        } else {
            result += "<ol>\n"
        }
        descendInto(orderedList)
        result += "</ol>\n"
    }

    mutating func visitUnorderedList(_ unorderedList: UnorderedList) {
        result += "<ul>\n"
        descendInto(unorderedList)
        result += "</ul>\n"
    }

    mutating func visitListItem(_ listItem: ListItem) {
        result += "<li>"
        if let checkbox = listItem.checkbox {
            let checked = checkbox == .checked ? " checked" : ""
            result += "<input type=\"checkbox\" disabled\(checked)> "
            isInCheckboxListItem = true
        }
        descendInto(listItem)
        isInCheckboxListItem = false
        result += "</li>\n"
    }

    // MARK: - Block leaves

    mutating func visitHeading(_ heading: Heading) {
        let plainText = extractPlainText(heading)
        let slug = makeSlug(plainText)
        result += "<h\(heading.level) id=\"\(escapeAttribute(slug))\">"
        descendInto(heading)
        result += "</h\(heading.level)>\n"
    }

    mutating func visitParagraph(_ paragraph: Paragraph) {
        if isInCheckboxListItem {
            descendInto(paragraph)
            isInCheckboxListItem = false
        } else {
            result += "<p>"
            descendInto(paragraph)
            result += "</p>\n"
        }
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) {
        let lang = codeBlock.language ?? ""
        if !lang.isEmpty {
            result += "<pre><code class=\"language-\(escapeAttribute(lang))\">"
        } else {
            result += "<pre><code>"
        }
        result += escapeHTML(codeBlock.code)
        result += "</code></pre>\n"
    }

    mutating func visitHTMLBlock(_ htmlBlock: HTMLBlock) {
        result += htmlBlock.rawHTML
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) {
        result += "<hr>\n"
    }

    // MARK: - Inline

    mutating func visitText(_ text: Text) {
        result += escapeHTML(text.string)
    }

    mutating func visitStrong(_ strong: Strong) {
        result += "<strong>"
        descendInto(strong)
        result += "</strong>"
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) {
        result += "<em>"
        descendInto(emphasis)
        result += "</em>"
    }

    mutating func visitInlineCode(_ inlineCode: InlineCode) {
        result += "<code>\(escapeHTML(inlineCode.code))</code>"
    }

    mutating func visitLink(_ link: Link) {
        let href = link.destination ?? ""
        result += "<a href=\"\(escapeAttribute(href))\">"
        descendInto(link)
        result += "</a>"
    }

    mutating func visitImage(_ image: Image) {
        var src = image.source ?? ""
        if !src.isEmpty && !src.hasPrefix("http://") && !src.hasPrefix("https://") && !src.hasPrefix("data:") {
            if src.hasPrefix("/") {
                src = "file://\(src)"
            } else {
                let fullPath = (fileDirectory as NSString).appendingPathComponent(src)
                src = "file://\(fullPath)"
            }
        }
        let alt = extractPlainText(image)
        let title = image.title ?? ""
        result += "<img src=\"\(escapeAttribute(src))\" alt=\"\(escapeAttribute(alt))\""
        if !title.isEmpty {
            result += " title=\"\(escapeAttribute(title))\""
        }
        result += ">"
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) {
        result += "\n"
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) {
        result += "<br>\n"
    }

    mutating func visitInlineHTML(_ inlineHTML: InlineHTML) {
        if Self.shouldPassThrough(inlineHTML) {
            result += inlineHTML.rawHTML
        } else {
            result += escapeHTML(inlineHTML.rawHTML)
        }
    }

    mutating func visitStrikethrough(_ strikethrough: Strikethrough) {
        result += "<del>"
        descendInto(strikethrough)
        result += "</del>"
    }

    // MARK: - Tables

    mutating func visitTable(_ table: Table) {
        result += "<table>\n"
        descendInto(table)
        result += "</table>\n"
    }

    mutating func visitTableHead(_ tableHead: Table.Head) {
        isInTableHead = true
        result += "<thead>\n"
        descendInto(tableHead)
        result += "</thead>\n"
        isInTableHead = false
    }

    mutating func visitTableBody(_ tableBody: Table.Body) {
        result += "<tbody>\n"
        descendInto(tableBody)
        result += "</tbody>\n"
    }

    mutating func visitTableRow(_ tableRow: Table.Row) {
        result += "<tr>"
        descendInto(tableRow)
        result += "</tr>\n"
    }

    mutating func visitTableCell(_ tableCell: Table.Cell) {
        let tag = isInTableHead ? "th" : "td"
        result += "<\(tag)>"
        descendInto(tableCell)
        result += "</\(tag)>"
    }

    // MARK: - Inline HTML

    private static let voidInlineTags: Set<String> = ["br", "img", "wbr"]

    private static let pairedInlineTags: Set<String> = [
        "a", "abbr", "b", "bdi", "bdo", "cite", "code", "del", "dfn", "em", "font", "i", "ins",
        "kbd", "mark", "q", "rp", "rt", "ruby", "s", "samp", "small", "span", "strike", "strong",
        "sub", "sup", "time", "tt", "u", "var",
    ]

    private static func parseTag(_ raw: String) -> (name: String, isClosing: Bool, isSelfClosing: Bool)? {
        guard raw.hasPrefix("<"), raw.hasSuffix(">") else { return nil }
        var body = raw.dropFirst().dropLast()
        let isClosing = body.hasPrefix("/")
        if isClosing { body = body.dropFirst() }
        let isSelfClosing = body.hasSuffix("/")
        let name = body.prefix { $0.isLetter || $0.isNumber || $0 == "-" }.lowercased()
        guard let first = name.first, first.isLetter else { return nil }
        return (name, isClosing, isSelfClosing)
    }

    /// Raw inline HTML is emitted only for comments, void tags, and known tags whose
    /// opening and closing tags are both in the same parent; anything else (placeholders
    /// such as `<field>`, or an unclosed `<code>`) is shown as literal text.
    private static func shouldPassThrough(_ inlineHTML: InlineHTML) -> Bool {
        let raw = inlineHTML.rawHTML
        if raw.hasPrefix("<!--") { return true }
        guard let tag = parseTag(raw) else { return false }
        if voidInlineTags.contains(tag.name) { return !tag.isClosing }
        guard pairedInlineTags.contains(tag.name), !tag.isSelfClosing, let parent = inlineHTML.parent else {
            return false
        }

        var open: [(name: String, index: Int)] = []
        var matched = Set<Int>()
        for (index, child) in parent.children.enumerated() {
            guard let html = child as? InlineHTML, let t = parseTag(html.rawHTML),
                  pairedInlineTags.contains(t.name), !t.isSelfClosing else { continue }
            if !t.isClosing {
                open.append((t.name, index))
            } else if let at = open.lastIndex(where: { $0.name == t.name }) {
                matched.insert(open[at].index)
                matched.insert(index)
                open.removeSubrange(at...)
            }
        }
        return matched.contains(inlineHTML.indexInParent)
    }

    // MARK: - Helpers

    private func escapeHTML(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private func escapeAttribute(_ text: String) -> String {
        escapeHTML(text)
    }

    private func extractPlainText(_ markup: Markup) -> String {
        var text = ""
        for child in markup.children {
            if let t = child as? Text {
                text += t.string
            } else if let c = child as? InlineCode {
                text += c.code
            } else {
                text += extractPlainText(child)
            }
        }
        return text
    }

    private func makeSlug(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "[^\\w\\s-]", with: "", options: .regularExpression)
            .replacingOccurrences(of: " ", with: "-")
    }
}
