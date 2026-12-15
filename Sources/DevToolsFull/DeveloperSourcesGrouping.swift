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

    /// The navigator's Group by Type (its ⋮ menu, as WebKit's Sources
    /// groups): Documents, Style Sheets, Scripts, Fetch and XHR, then the
    /// source-mapped originals, each by origin and folder. A group with
    /// nothing in it is left out.
    static let groupByTypeKey = "DeveloperSourcesGroupByType"

    static func byType(_ resources: [SourceResource], authored: [SourceResource]) -> [SourceTreeNode] {
        let kinds: [(id: String, name: String, types: Set<String>)] = [
            ("documents", "Documents", ["Document"]),
            ("stylesheets", "Style Sheets", ["Stylesheet"]),
            ("scripts", "Scripts", ["Script"]),
            ("fetch", "Fetch and XHR", ["XHR", "Fetch"]),
        ]
        var nodes: [SourceTreeNode] = []
        var placed = Set<String>()
        for kind in kinds {
            let own = resources.filter { kind.types.contains($0.type) }
            placed.formUnion(own.map(\.id))
            guard !own.isEmpty else { continue }
            let id = "type:" + kind.id
            nodes.append(SourceTreeNode(id: id, name: kind.name, kind: .folder, children: origins(own, under: id)))
        }
        let rest = resources.filter { !placed.contains($0.id) }
        if !rest.isEmpty {
            nodes.append(SourceTreeNode(id: "type:other", name: "Other", kind: .folder, children: origins(rest, under: "type:other")))
        }
        let originals = self.authored(authored)
        if !originals.isEmpty {
            nodes.append(SourceTreeNode(id: "type:authored", name: "Source Maps", kind: .folder, children: originals))
        }
        return nodes
    }
}
