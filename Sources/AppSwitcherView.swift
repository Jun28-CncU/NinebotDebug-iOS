import SwiftUI

/// 两套互不相干的工具合在一个 App 里：
/// - 仪表调试：No.9 的 Encryption2 + DIS/TFT 固件写入
/// - BFG 校准：电量校准流程（WKWebView + 另一套 BLE 协议）
struct AppSwitcherView: View {
    private enum Tool: String, CaseIterable, Identifiable {
        case dash = "仪表调试"
        case bfg = "BFG 校准"

        var id: String { rawValue }
        var symbol: String { self == .dash ? "wrench.and.screwdriver.fill" : "battery.100.bolt" }
    }

    @AppStorage("app.selectedTool") private var selectionRaw = Tool.dash.rawValue
    @State private var showPicker = false

    private var selection: Tool {
        get { Tool(rawValue: selectionRaw) ?? .dash }
        nonmutating set { selectionRaw = newValue.rawValue }
    }

    var body: some View {
        Group {
            switch selection {
            case .dash: RootView()
            case .bfg: ContentView()
            }
        }
        .overlay(alignment: .topTrailing) {
            Menu {
                ForEach(Tool.allCases) { tool in
                    Button {
                        selection = tool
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
}
