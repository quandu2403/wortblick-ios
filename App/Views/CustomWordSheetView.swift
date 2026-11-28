import SwiftUI
import UIKit

/// Sheet for creating a single German word OR bulk-pasting an entire personal vocabulary list.
public struct CustomWordSheetView: View {
    public let onSavedWord: (String, Bool) -> Void

    @EnvironmentObject private var store: StudyStore
    @Environment(\.dismiss) private var dismiss

    @State private var modeTab: Int = CommandLine.arguments.contains("-qaDemoBulkPaste") ? 1 : 0

    // Single-word form state
    @State private var pos: PartOfSpeech = .noun
    @State private var article: GrammaticalGender = .der
    @State private var cefr: String = "A2"
    @State private var headword: String = ""
    @State private var morphology: String = ""
    @State private var meaningVi: String = ""
    @State private var definitionDe: String = ""
    @State private var exampleDe: String = ""

    // Bulk-paste state
    @State private var bulkCefr: String = "A2"
    @State private var bulkText: String = CommandLine.arguments.contains("-qaDemoBulkPaste")
        ? Self.sampleBulkList
        : ""

    private static let sampleBulkList = """
    der Mietvertrag (die Mietverträge) - Hợp đồng thuê nhà | Bitte unterschreiben Sie den Mietvertrag.
    die Krankmeldung (die Krankmeldungen) - Giấy báo nghỉ ốm
    das Einschreiben (die Einschreiben) - Thư bảo đảm gửi bưu điện
    vereinbaren - Thỏa thuận, chốt lịch hẹn | Wir vereinbaren einen neuen Termin.
    zuverlässig - Đáng tin cậy, đúng hẹn
    """

    public init(onSavedWord: @escaping (String, Bool) -> Void) {
        self.onSavedWord = onSavedWord
    }

    private var parsedBulkPreview: [VocabWord] {
        CustomWordParser.parseBulk(bulkText, defaultCefr: bulkCefr)
    }

    private var canSaveSingle: Bool {
        !headword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !meaningVi.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    modeSwitcher

                    if modeTab == 0 {
                        singleCreatorSection
                    } else {
                        bulkImporterSection
                    }
                }
                .padding(18)
            }
            .background(KarteiTheme.warmAlabaster.ignoresSafeArea())
            .navigationTitle("Thêm từ vựng cá nhân")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }

    private var modeSwitcher: some View {
        HStack(spacing: 4) {
            tabPill(title: "Tạo từng từ", icon: "plus.circle.fill", tag: 0)
            tabPill(title: "Dán cả danh sách", icon: "doc.on.clipboard.fill", tag: 1)
        }
        .padding(4)
        .background(KarteiTheme.softStone, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func tabPill(title: String, icon: String, tag: Int) -> some View {
        let active = modeTab == tag
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                modeTab = tag
            }
        } label: {
            Label(title, systemImage: icon)
                .font(.system(size: 13, weight: active ? .bold : .medium, design: .rounded))
                .foregroundStyle(active ? KarteiTheme.obsidian : KarteiTheme.mutedInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(active ? KarteiTheme.porcelain : Color.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Single Word Creator

    private var singleCreatorSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("LOẠI TỪ & TRÌNH ĐỘ")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.mutedInk)

                HStack(spacing: 8) {
                    ForEach(PartOfSpeech.allCases, id: \.self) { item in
                        let active = pos == item
                        Button {
                            pos = item
                        } label: {
                            Text("\(item.vietnameseLabel) (\(item.symbol))")
                                .font(.system(size: 12.5, weight: active ? .bold : .medium, design: .rounded))
                                .foregroundStyle(active ? .white : KarteiTheme.obsidian)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(active ? KarteiTheme.obsidian : KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(active ? Color.clear : KarteiTheme.subtleBorder, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if pos == .noun {
                    HStack(spacing: 8) {
                        genderChoiceButton(.der, color: KarteiTheme.derInk, tint: KarteiTheme.derTint)
                        genderChoiceButton(.die, color: KarteiTheme.dieInk, tint: KarteiTheme.dieTint)
                        genderChoiceButton(.das, color: KarteiTheme.dasInk, tint: KarteiTheme.dasTint)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("TỪ TIẾNG ĐỨC & NGHĨA TIẾNG VIỆT")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.mutedInk)

                HStack(spacing: 8) {
                    TextField(pos == .noun ? "Ví dụ: Bahnhof, Prüfung..." : (pos == .verb ? "Ví dụ: mit·bringen, buchen..." : "Ví dụ: pünktlich, gemütlich..."), text: $headword)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .textInputAutocapitalization(pos == .noun ? .words : .never)
                        .autocorrectionDisabled()

                    if !headword.isEmpty {
                        Button {
                            let prefix = pos == .noun ? "\(article.rawValue) " : ""
                            store.speakGerman(prefix + headword)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(KarteiTheme.obsidian)
                                .frame(width: 34, height: 34)
                                .background(KarteiTheme.warmAlabaster, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12)
                .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))

                TextField("Nghĩa tiếng Việt (bắt buộc) — VD: Hợp đồng thuê nhà", text: $meaningVi)
                    .font(.system(size: 15))
                    .padding(12)
                    .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))

                TextField(morphologyPlaceholder, text: $morphology)
                    .font(.system(size: 13.5))
                    .autocorrectionDisabled()
                    .padding(12)
                    .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("GỢI Ý ĐỨC & VÍ DỤ (TÙY CHỌN)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.mutedInk)
                    Spacer()
                    Picker("CEFR", selection: $cefr) {
                        Text("A1").tag("A1")
                        Text("A2").tag("A2")
                        Text("B1").tag("B1")
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 135)
                }

                TextField("Câu gợi ý tiếng Đức trên Lock Screen (để trống tự điền)", text: $definitionDe)
                    .font(.system(size: 13.5))
                    .padding(12)
                    .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))

                TextField("Câu ví dụ tiếng Đức (tùy chọn)", text: $exampleDe)
                    .font(.system(size: 13.5))
                    .padding(12)
                    .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
            }

            VStack(spacing: 10) {
                Button {
                    saveSingle(pinToLock: false)
                } label: {
                    Label("Lưu vào Kho từ cá nhân", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(canSaveSingle ? KarteiTheme.obsidian : KarteiTheme.mutedInk.opacity(0.4), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(!canSaveSingle)

                Button {
                    saveSingle(pinToLock: true)
                } label: {
                    Label("Lưu & Ghim ngay lên Màn hình khóa", systemImage: "pin.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(canSaveSingle ? KarteiTheme.derInk : KarteiTheme.mutedInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(KarteiTheme.derTint, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(!canSaveSingle)
            }
            .padding(.top, 4)
        }
    }

    private func genderChoiceButton(_ g: GrammaticalGender, color: Color, tint: Color) -> some View {
        let selected = article == g
        return Button {
            article = g
        } label: {
            VStack(spacing: 2) {
                Text(g.rawValue)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(color)
                Text(g.vietnameseName)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(KarteiTheme.secondaryInk)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(selected ? tint : KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(selected ? color : KarteiTheme.subtleBorder, lineWidth: selected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var morphologyPlaceholder: String {
        switch pos {
        case .noun: return "Số nhiều (tùy chọn) — VD: die Bahnhöfe hoặc -e"
        case .verb: return "Dạng chia (tùy chọn) — VD: er bringt mit · hat mitgebracht"
        case .adjective: return "So sánh hơn (tùy chọn) — VD: pünktlicher · am pünktlichsten"
        }
    }

    private func saveSingle(pinToLock: Bool) {
        guard let word = CustomWordParser.buildWord(
            pos: pos,
            article: pos == .noun ? article : nil,
            headword: headword,
            morphology: morphology,
            meaningVi: meaningVi,
            definitionDe: definitionDe,
            exampleDe: exampleDe,
            exampleVi: nil,
            cefr: cefr
        ) else { return }
        store.addCustomWord(word, pinToLock: pinToLock)
        dismiss()
        onSavedWord(word.id, pinToLock)
    }

    // MARK: - Bulk Paste Importer

    private var bulkImporterSection: some View {
        let preview = parsedBulkPreview

        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("DÁN NHANH TỪ GHI CHÚ / ZALO / EXCEL")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.mutedInk)
                Text("Mỗi dòng 1 từ theo dạng:  từ tiếng Đức - nghĩa tiếng Việt  (có thể kèm số nhiều trong ngoặc và câu Đức sau dấu |).")
                    .font(.system(size: 12.5))
                    .foregroundStyle(KarteiTheme.secondaryInk)
            }

            HStack(spacing: 8) {
                Button {
                    if let clip = UIPasteboard.general.string, !clip.isEmpty {
                        bulkText = clip
                    }
                } label: {
                    Label("Dán Clipboard", systemImage: "doc.on.clipboard")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.obsidian)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(KarteiTheme.porcelain, in: Capsule())
                        .overlay(Capsule().stroke(KarteiTheme.subtleBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button {
                    bulkText = Self.sampleBulkList
                } label: {
                    Label("Chèn 5 từ mẫu", systemImage: "sparkles")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(KarteiTheme.derInk)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(KarteiTheme.derTint, in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Picker("Cấp", selection: $bulkCefr) {
                    Text("A1").tag("A1")
                    Text("A2").tag("A2")
                    Text("B1").tag("B1")
                }
                .pickerStyle(.segmented)
                .frame(width: 115)
            }

            ZStack(alignment: .topLeading) {
                TextEditor(text: $bulkText)
                    .font(.system(size: 13.5, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 150)
                    .padding(10)
                    .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))

                if bulkText.isEmpty {
                    Text("der Termin (die Termine) - Cuộc hẹn\ndie Rechnung - Hóa đơn thanh toán\nan·melden - Đăng ký")
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundStyle(KarteiTheme.mutedInk.opacity(0.65))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 18)
                        .allowsHitTesting(false)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("XEM TRƯỚC TỰ ĐỘNG NHẬN DIỆN")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.mutedInk)
                    Spacer()
                    Text("\(preview.count) từ hợp lệ")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(preview.isEmpty ? KarteiTheme.mutedInk : KarteiTheme.dasInk)
                }

                ForEach(preview.prefix(6)) { item in
                    HStack(spacing: 8) {
                        Text(item.displayTitle)
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .foregroundStyle(KarteiTheme.inAppColor(for: item.accentKind))
                        Text(item.pos.symbol)
                            .font(.system(size: 11.5, design: .serif))
                            .italic()
                            .foregroundStyle(KarteiTheme.mutedInk)
                        if let pl = item.pluralDisplay {
                            Text(pl)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(KarteiTheme.pluralInk)
                        }
                        Spacer()
                        Text(item.meaningVi)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(KarteiTheme.obsidian)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
                }
            }

            Button {
                let added = store.addCustomWordsBulk(preview)
                let firstId = preview.first?.id
                dismiss()
                if added > 0, let firstId {
                    onSavedWord(firstId, false)
                }
            } label: {
                Label("Nhập \(preview.count) từ vào Kho cá nhân", systemImage: "tray.and.arrow.down.fill")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(!preview.isEmpty ? KarteiTheme.obsidian : KarteiTheme.mutedInk.opacity(0.4), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(preview.isEmpty)
        }
    }
}
