import Foundation

/// A starter diagram. M2 ships the core types; M4 adds a template for every supported type.
enum DiagramTemplate: String, CaseIterable, Identifiable {
    case flowchart, sequence, classDiagram, state, entityRelationship
    case userJourney, gantt, pie, mindmap, timeline, gitGraph

    var id: String { rawValue }

    var name: String {
        switch self {
        case .flowchart: "Flowchart"
        case .sequence: "Sequence"
        case .classDiagram: "Class"
        case .state: "State"
        case .entityRelationship: "Entity Relationship"
        case .userJourney: "User Journey"
        case .gantt: "Gantt"
        case .pie: "Pie"
        case .mindmap: "Mindmap"
        case .timeline: "Timeline"
        case .gitGraph: "Git Graph"
        }
    }

    var systemImage: String {
        switch self {
        case .flowchart: "point.3.connected.trianglepath.dotted"
        case .sequence: "arrow.left.arrow.right"
        case .classDiagram: "square.split.2x1"
        case .state: "circle.dotted"
        case .entityRelationship: "tablecells"
        case .userJourney: "figure.walk"
        case .gantt: "chart.bar.xaxis"
        case .pie: "chart.pie"
        case .mindmap: "brain"
        case .timeline: "clock"
        case .gitGraph: "arrow.triangle.branch"
        }
    }

    var code: String {
        switch self {
        case .flowchart:
            """
            flowchart TD
                A[Start] --> B{Decision}
                B -- Yes --> C[Do it]
                B -- No --> D[Skip it]
                C --> E[End]
                D --> E
            """
        case .sequence:
            """
            sequenceDiagram
                participant A as Alice
                participant B as Bob
                A->>B: Hello Bob
                B-->>A: Hi Alice
            """
        case .classDiagram:
            """
            classDiagram
                class Animal {
                    +String name
                    +eat()
                }
                class Dog {
                    +bark()
                }
                Animal <|-- Dog
            """
        case .state:
            """
            stateDiagram-v2
                [*] --> Idle
                Idle --> Running : start
                Running --> Idle : stop
                Running --> [*]
            """
        case .entityRelationship:
            """
            erDiagram
                CUSTOMER ||--o{ ORDER : places
                ORDER ||--|{ LINE_ITEM : contains
            """
        case .userJourney:
            """
            journey
                title My day
                section Morning
                    Wake up: 3: Me
                    Coffee: 5: Me
                section Work
                    Write code: 4: Me
            """
        case .gantt:
            """
            gantt
                title Plan
                dateFormat YYYY-MM-DD
                section Build
                Design :a1, 2026-01-01, 7d
                Code   :after a1, 10d
            """
        case .pie:
            """
            pie title Pets
                "Dogs" : 40
                "Cats" : 35
                "Fish" : 25
            """
        case .mindmap:
            """
            mindmap
              root((Sereia))
                Write
                Preview
                Export
            """
        case .timeline:
            """
            timeline
                title History
                2024 : Started
                2025 : Grew
                2026 : Shipped
            """
        case .gitGraph:
            """
            gitGraph
                commit
                branch feature
                commit
                checkout main
                merge feature
            """
        }
    }
}
