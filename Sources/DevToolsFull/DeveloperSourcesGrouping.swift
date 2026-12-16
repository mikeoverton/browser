import Foundation

// The Sources navigator's "Group by Authored/Deployed" (its ⋮ menu, as in
// Chrome): the Page tree split in two, the files source maps name under
// Authored, the files the page loaded under Deployed.

extension SourceTree {
    /// UserDefaults key for the navigator's toggle; off by default, as in Chrome.
    static let groupByAuthoredKey = "DeveloperSourcesGroupByAuthored"
    static let authoredGroupID = "group:authored"
    static let deployedGroupID = "group:deployed"

    /// The Page tree grouped: "Authored", the source-mapped originals by
    /// origin and folder; then "Deployed", the frames and the files they
    /// loaded. A group with nothing in it is left out.
    static func grouped(_ resources: [SourceResource], frames: [DeveloperToolsSession.ResourceFrame],
                        authored: [SourceResource]) -> [SourceTreeNode] {
        var nodes: [SourceTreeNode] = []
        let originals = self.authored(authored)
        if !originals.isEmpty {
            nodes.append(SourceTreeNode(id: authoredGroupID, name: "Authored", kind: .folder, children: originals))
        }
        let deployed = build(resources, frames: frames)
        if !deployed.isEmpty {
            nodes.append(SourceTreeNode(id: deployedGroupID, name: "Deployed", kind: .folder, children: deployed))
        }
        return nodes
    }

    /// The navigator's By Type view, as WebKit's Sources lays it out: the
    /// page's host, then one folder a kind of file (Documents, Fetch and
    /// XHR, Fonts, Images, Other, Scripts, Style Sheets), in name order,
    /// each a flat list with no folders: a file from another host says
    /// which. The source-mapped originals follow, as Source Maps.
    static let groupByTypeKey = "DeveloperSourcesGroupByType"

    static func byType(_ resources: [SourceResource], media: [SourceResource], authored: [SourceResource],
                       host: String?) -> [SourceTreeNode] {
        let names: [String: String] = [
            "Document": "Documents", "Stylesheet": "Style Sheets", "Script": "Scripts",
            "XHR": "Fetch and XHR", "Fetch": "Fetch and XHR", "Image": "Images", "Font": "Fonts", "Media": "Media",
        ]
        let top = host ?? resources.first.map { origin(of: $0.url) } ?? "Page"
        let topID = "type|o:" + top
        let grouped = Dictionary(grouping: resources + media) { names[$0.type] ?? "Other" }
        var groups: [SourceTreeNode] = grouped.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }.map { group in
            let id = topID + "|g:" + group
            let files = grouped[group]!
                .map { ($0, flatName($0.url, host: top)) }
                .sorted { $0.1.localizedStandardCompare($1.1) == .orderedAscending }
                .map { SourceTreeNode(id: $0.0.id, name: $0.1, kind: .file($0.0)) }
            return SourceTreeNode(id: id, name: group, kind: .folder, children: files)
        }
        let originals = self.authored(authored)
        if !originals.isEmpty {
            groups.append(SourceTreeNode(id: topID + "|g:maps", name: "Source Maps", kind: .folder, children: originals))
        }
        return groups.isEmpty ? [] : [SourceTreeNode(id: topID, name: top, kind: .origin, children: groups)]
    }

    /// A file's name in a flat list: its own name, "— host" after it when
    /// the host isn't the page's, and a data: URL cut short in the middle.
    static func flatName(_ url: String, host: String) -> String {
        if url.lowercased().hasPrefix("data:") {
            return url.count > 34 ? String(url.prefix(24)) + "…" + String(url.suffix(4)) : url
        }
        let name = fileName(url)
        let from = origin(of: url)
        return from == host || from == "(no domain)" ? name : name + " — " + from
    }
}
