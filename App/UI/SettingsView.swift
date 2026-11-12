// MIT License
// Copyright (c) 2026 MacUtils

import SwiftUI

enum SettingsPage: String, CaseIterable, Identifiable {
    case overview
    case vietnamese
    case window
    case mouse
    case general

    var id: String {
        rawValue
    }

    var title: LocalizedStringResource {
        switch self {
        case .overview:
            return "Overview"
        case .vietnamese:
            return "Vietnamese"
        case .window:
            return "Windows"
        case .mouse:
            return "Mouse"
        case .general:
            return "General"
        }
    }

    var symbol: String {
        switch self {
        case .overview:
            return "square.grid.2x2.fill"
        case .vietnamese:
            return "character.bubble.fill"
        case .window:
            return "macwindow"
        case .mouse:
            return "computermouse.fill"
        case .general:
            return "gearshape.fill"
        }
    }

    var color: Color {
        switch self {
        case .overview:
            return .accentColor
        case .vietnamese:
            return .red
        case .window:
            return .blue
        case .mouse:
            return .indigo
        case .general:
            return .gray
        }
    }
}

enum SettingsWindow {
    static let id = "settings"
    static let size = CGSize(width: 780, height: 600)
}

struct SettingsView: View {
    let model: AppModel
    @State var page: SettingsPage = .overview
    var size = SettingsWindow.size

    var body: some View {
        NavigationSplitView {
            List(SettingsPage.allCases, selection: $page) { page in
                Label {
                    Text(page.title)
                } icon: {
                    SettingsIcon(symbol: page.symbol, color: page.color)
                }
                .tag(page)
            }
            .navigationSplitViewColumnWidth(190)
        } detail: {
            detail
                .navigationTitle(Text(page.title))
        }
        .frame(width: size.width, height: size.height)
    }

    @ViewBuilder private var detail: some View {
        switch page {
        case .overview:
            OverviewPage(model: model) { page = $0 }
        case .vietnamese:
            VietnamesePage(settings: model.vietnamese)
        case .window:
            WindowPage(settings: model.window, unavailableCombos: model.unavailableCombos)
        case .mouse:
            MousePage(settings: model.mouse, devices: model.devices)
        case .general:
            GeneralPage(model: model)
        }
    }
}
