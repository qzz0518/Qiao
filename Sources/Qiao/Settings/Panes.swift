import AppKit
import SwiftUI

// MARK: 快捷键

struct ShortcutPane: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            if case .failed(let status) = model.listener {
                Banner(symbol: "exclamationmark.triangle.fill", tint: Palette.danger, text: AppModel.describe(status))
            }

            SettingsSection(title: "触发", subtitle: "在 Logi Options+ 里，给鼠标按键设置同一个组合键。") {
                SettingsCard {
                    SettingRow(title: "触发快捷键", subtitle: "听到它，就发送下面的输出。") {
                        ShortcutRecorder(
                            shortcut: $model.config.trigger,
                            problem: model.triggerProblem,
                            onRecordingChange: recording
                        )
                    }
                }
            }

            SettingsSection(title: "输出", subtitle: "和豆包「免按模式」的快捷键保持一致，默认是 左⌃ + J。豆包分左右修饰键，这里录的时候也会记下是哪一边。") {
                SettingsCard {
                    SettingRow(title: "输出快捷键") {
                        ShortcutRecorder(
                            shortcut: $model.config.output,
                            allowsModifierOnly: true,
                            sided: true,
                            problem: model.outputProblem,
                            onRecordingChange: recording
                        )
                    }
                    CardDivider()
                    SettingRow(title: "重复次数", subtitle: "按一次就是 1。旧版豆包要双击单独的 ⌃ 时设成 2。") {
                        NumberStepper(value: $model.config.repeatCount, range: BridgeConfig.repeatRange)
                    }
                    CardDivider()
                    SettingRow(title: "按下时长") {
                        NumberStepper(value: $model.config.holdMilliseconds, range: BridgeConfig.millisecondRange, step: 10, unit: "ms")
                    }
                    CardDivider()
                    SettingRow(title: "间隔") {
                        NumberStepper(value: $model.config.gapMilliseconds, range: BridgeConfig.millisecondRange, step: 10, unit: "ms")
                    }
                }
                Footnote(text: "目标 App 没反应时，把按下时长和间隔都调到 100 ms 试试。")
            }

            SettingsCard {
                SettingRow(title: "测试输出", subtitle: "马上发送一次 \(model.config.outputSummary)，不用按触发键。") {
                    PillButton(title: "发送", systemImage: "paperplane.fill", prominent: true, action: model.testOutput)
                        .disabled(!model.isTrusted)
                }
                if model.config != .defaultValue {
                    CardDivider()
                    SettingRow(title: "恢复默认", subtitle: "⌘O → 左⌃J，按下 50 ms，间隔 10 ms。") {
                        PillButton(title: "恢复") {
                            withAnimation(Motion.spring) { model.config = .defaultValue }
                        }
                    }
                }
            }
        }
    }

    private func recording(_ isRecording: Bool) {
        isRecording ? model.beginRecording() : model.endRecording()
    }
}

// MARK: 通用

struct GeneralPane: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SettingsSection(title: "启动") {
                LoginItemCard(loginItem: model.loginItem)
            }

            SettingsSection(title: "状态栏") {
                SettingsCard {
                    ToggleRow(
                        title: "隐藏状态栏图标",
                        subtitle: "隐藏后照常工作。再次打开 Qiao，会回到这个窗口。",
                        isOn: $model.hidesStatusItem
                    )
                }
            }

            SettingsSection(title: "监听") {
                SettingsCard {
                    SettingRow(title: "重启监听", subtitle: "重新注册触发快捷键。重装或重新授权后不灵时用。") {
                        PillButton(title: "重启", systemImage: "arrow.clockwise", action: model.restartListener)
                    }
                    CardDivider()
                    SettingRow(title: "运行日志", subtitle: "~/Library/Logs/Qiao") {
                        PillButton(title: "在 Finder 中显示", action: revealLog)
                    }
                }
            }

            SettingsCard {
                SettingRow(title: "退出 Qiao", subtitle: "退出后，鼠标按键不再转换。") {
                    PillButton(title: "退出") { NSApp.terminate(nil) }
                }
            }
        }
    }

    private func revealLog() {
        let folder = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/Qiao", isDirectory: true)
        let log = folder.appendingPathComponent("qiao.log")
        if FileManager.default.fileExists(atPath: log.path) {
            NSWorkspace.shared.activateFileViewerSelecting([log])
        } else {
            NSWorkspace.shared.open(FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs"))
        }
    }
}

private struct LoginItemCard: View {
    @ObservedObject var loginItem: LoginItem

    var body: some View {
        SettingsCard {
            ToggleRow(
                title: "登录时启动",
                isOn: Binding(get: { loginItem.isEnabled || loginItem.needsApproval }, set: loginItem.setEnabled)
            )
            if loginItem.needsApproval {
                CardDivider()
                SettingRow(title: "需要你的允许", subtitle: "在系统设置的「登录项」里允许 Qiao。") {
                    PillButton(title: "打开系统设置…", action: LoginItem.openLoginItemsSettings)
                }
            }
            if let error = loginItem.lastError {
                CardDivider()
                SettingRow(title: "无法更改登录项", subtitle: error) { EmptyView() }
            }
        }
        .onAppear { loginItem.refresh() }
    }
}

// MARK: 权限

struct PermissionPane: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SettingsCard {
                HStack(spacing: 12) {
                    Image(systemName: model.isTrusted ? "checkmark.shield.fill" : "hand.raised.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(model.isTrusted ? Palette.positive : Palette.warning, in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.isTrusted ? "已获得辅助功能权限" : "还没有辅助功能权限")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text(model.isTrusted ? "可以替你按下输出快捷键了。" : "没有它，听得到触发键，却发不出按键。")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    if model.isTrusted {
                        PillButton(title: "打开系统设置…", action: AppModel.openAccessibilitySettings)
                    } else {
                        PillButton(title: "引导授权", prominent: true, action: model.guidePermission)
                    }
                }
                .padding(14)
                .animation(Motion.spring, value: model.isTrusted)
            }

            if !model.isTrusted {
                SettingsSection(title: "怎么授权") {
                    SettingsCard {
                        Step(number: 1, text: "点「引导授权」，系统设置会打开「辅助功能」，旁边有一张卡片。")
                        CardDivider()
                        Step(number: 2, text: "把卡片上的 Qiao 拖进列表，打开它的开关。")
                        CardDivider()
                        Step(number: 3, text: "卡片打勾后自己消失，这里也会变成已授权。")
                    }
                }
            }

            Footnote(text: "更新或重装后失效：在列表里把它的开关关掉再打开，然后到「通用」点一下重启监听。")
        }
    }

    private struct Step: View {
        let number: Int
        let text: String

        var body: some View {
            HStack(spacing: 12) {
                Text("\(number)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.accent)
                    .frame(width: 22, height: 22)
                    .background(Palette.accent.opacity(0.14), in: Circle())
                Text(text)
                    .font(.system(size: 13))
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
        }
    }
}

// MARK: 关于

struct AboutPane: View {
    var body: some View {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String
        let build = info["CFBundleVersion"] as? String
        VStack(spacing: 8) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: 112, height: 112)
                .padding(.bottom, 4)
            Text(verbatim: "Qiao")
                .font(.system(size: 24, weight: .bold, design: .rounded))
            Text(version.map { "版本 \($0)（\(build ?? "–")）" } ?? "开发版本")
                .font(.system(size: 12).monospacedDigit())
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            Text("把鼠标按键发出的快捷键，换成豆包语音输入认得的按键。")
                .font(.system(size: 13))
                .padding(.top, 6)
            HStack(spacing: 10) {
                LinkPill(url: "https://github.com/qzz0518/Qiao", label: "GitHub") {
                    GitHubGlyph().fill(.primary).frame(width: 13.5, height: 13.5)
                }
                LinkPill(url: "https://x.com/zerah_eth", label: "zerah_eth") {
                    XGlyph().fill(.primary, style: FillStyle(eoFill: true)).frame(width: 12, height: 12)
                }
            }
            .padding(.top, 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 28)
    }

    private struct LinkPill<Glyph: View>: View {
        let url: String
        let label: String
        @ViewBuilder let glyph: Glyph

        var body: some View {
            Link(destination: URL(string: url)!) {
                HStack(spacing: 6) {
                    glyph
                    Text(verbatim: label)
                }
                .font(.system(size: 12.5, weight: .medium))
                .padding(.horizontal, 14)
                .frame(height: 28)
                .background(.primary.opacity(0.08), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        }
    }
}

// MARK: Shared

/// A one-line problem report at the top of a pane.
struct Banner: View {
    let symbol: String
    let tint: Color
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 12.5, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
