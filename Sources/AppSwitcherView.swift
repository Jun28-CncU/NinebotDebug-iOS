import SwiftUI

extension Notification.Name {
    /// BFG 设置页里的「切换到仪表调试」按钮会发这个通知
    static let switchToDashboardTool = Notification.Name("switchToDashboardTool")
    /// 离开某一套工具前，通知它断开 BLE
    static let tearDownDashboardBle = Notification.Name("tearDownDashboardBle")
    static let tearDownBfgBle = Notification.Name("tearDownBfgBle")
}

/// 两套互不相干的工具合在一个 App 里：
/// - 仪表调试：No.9 的 Encryption2 + DIS/TFT 固件写入
/// - BFG 校准：电量校准（它自己的 BLE 协议与三页导航）
///
/// 切换器只在「仪表调试」页显示，避免和 BFG 自带的右上角设置按钮重叠。
struct AppSwitcherView: View {
    enum Tool: String, CaseIterable, Identifiable {
        case dash = "仪表调试"
        case bfg = "BFG 校准"

        var id: String { rawValue }
        var symbol: String { self == .dash ? "wrench.and.screwdriver.fill" : "battery.100.bolt" }
    }

    @AppStorage("app.selectedTool") private var selectionRaw = Tool.dash.rawValue

    private var selection: Tool {
        get { Tool(rawValue: selectionRaw) ?? .dash }
        nonmutating set { selectionRaw = newValue.rawValue }
    }

    var body: some View {
        Group {
            switch selection {
            case .dash:
                RootView()
                    .overlay(alignment: .topTrailing) { switchMenu }
            case .bfg:
                ContentView()
                    .onReceive(NotificationCenter.default.publisher(for: .switchToDashboardTool)) { _ in
                        switchTo(.dash)
                    }
            }
        }
    }

    /// 切换工具前先断开当前工具的 BLE，避免同一个仪表被两条链路占用
    private func switchTo(_ tool: Tool) {
        guard tool != selection else { return }
        switch selection {
        case .dash:
            NotificationCenter.default.post(name: .tearDownDashboardBle, object: nil)
        case .bfg:
            NotificationCenter.default.post(name: .tearDownBfgBle, object: nil)
        }
        selection = tool
    }

    private var switchMenu: some View {
        Menu {
            ForEach(Tool.allCases) { tool in
                Button {
                    switchTo(tool)
                } label: {
                    Label(tool.rawValue, systemImage: selection == tool ? "checkmark" : tool.symbol)
                }
            }
        } label: {
            Image(systemName: "square.grid.2x2.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.black.opacity(0.35)))
                .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
        }
        .padding(.trailing, 14)
        .padding(.top, 6)
    }
}
