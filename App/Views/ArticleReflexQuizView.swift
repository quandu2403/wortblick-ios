import Combine
import SwiftUI

/// 60-second `der / die / das` reflex quiz matching Stitch Screen 04.
public struct ArticleReflexQuizView: View {
    public let onClose: () -> Void

    @EnvironmentObject private var store: StudyStore
    @State private var questions: [VocabWord] = []
    @State private var currentIndex = 0
    @State private var selectedGender: GrammaticalGender?
    @State private var secondsRemaining = 60
    @State private var streak = 0
    @State private var correctCount = 0
    @State private var isFinished = false

    private let totalQuestions = 10
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    public init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    private var currentWord: VocabWord? {
        guard questions.indices.contains(currentIndex) else { return nil }
        return questions[currentIndex]
    }

    public var body: some View {
        VStack(spacing: 14) {
            topProgressBar

            if isFinished {
                finishedCard
                    .SpacerBeforeBottom()
            } else if let word = currentWord {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        promptCard(for: word)
                        optionsStack(for: word)

                        if selectedGender != nil {
                            ruleTipCard(for: word)
                            nextQuestionButton
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .background(KarteiTheme.warmAlabaster.ignoresSafeArea())
        .onAppear {
            if questions.isEmpty {
                startRound()
            }
        }
        .onReceive(timer) { _ in
            guard !isFinished, secondsRemaining > 0 else { return }
            secondsRemaining -= 1
            if secondsRemaining == 0 {
                isFinished = true
            }
        }
    }

    private var topProgressBar: some View {
        HStack(spacing: 10) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(KarteiTheme.obsidian)
                    .frame(width: 34, height: 34)
                    .background(KarteiTheme.porcelain, in: Circle())
                    .overlay(Circle().stroke(KarteiTheme.subtleBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("TIẾN ĐỘ")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.mutedInk)
                    Spacer()
                    Text("\(min(currentIndex + 1, max(1, questions.count))) / \(max(1, questions.count))")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(KarteiTheme.obsidian)
                }
                GeometryReader { geo in
                    let denom = max(1, questions.count)
                    let progress = Double(min(currentIndex + 1, denom)) / Double(denom)
                    ZStack(alignment: .leading) {
                        Capsule().fill(KarteiTheme.softStone)
                        Capsule()
                            .fill(KarteiTheme.obsidian)
                            .frame(width: max(8, geo.size.width * progress))
                    }
                }
                .frame(height: 5)
            }

            HStack(spacing: 4) {
                Image(systemName: "clock")
                    .font(.system(size: 11, weight: .semibold))
                Text(String(format: "00:%02d", secondsRemaining))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
            }
            .foregroundStyle(secondsRemaining <= 10 ? KarteiTheme.dieInk : KarteiTheme.obsidian)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(KarteiTheme.porcelain, in: Capsule())
            .overlay(Capsule().stroke(KarteiTheme.subtleBorder, lineWidth: 1))

            HStack(spacing: 3) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(KarteiTheme.adjInk)
                Text("Chuỗi x\(streak)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: 0x92400E))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color(hex: 0xFEF3C7), in: Capsule())
        }
    }

    private func promptCard(for word: VocabWord) -> some View {
        let revealed = selectedGender != nil
        let accentColor = KarteiTheme.inAppColor(for: word.accentKind)

        return VStack(spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(revealed ? accentColor : KarteiTheme.dasInk)
                        .frame(width: 6, height: 6)
                    Text("PHẢN XẠ MẠO TỪ · \(word.cefr)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(0.6)
                        .foregroundStyle(KarteiTheme.secondaryInk)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(KarteiTheme.warmAlabaster, in: Capsule())

                Spacer()

                Button {
                    store.speakGerman(revealed ? word.spokenDisplayTitle : word.spokenWord)
                } label: {
                    Image(systemName: "speaker.wave.2")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(KarteiTheme.obsidian)
                        .frame(width: 34, height: 34)
                        .background(KarteiTheme.warmAlabaster, in: Circle())
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if revealed, let article = word.article {
                    Text(article.rawValue)
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundStyle(accentColor)
                        .underline(true, color: accentColor)
                } else {
                    Text("___")
                        .font(.system(size: 30, weight: .bold, design: .monospaced))
                        .foregroundStyle(KarteiTheme.mutedInk)
                }

                Text(word.headword)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundStyle(KarteiTheme.obsidian)
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
            }
            .padding(.top, 4)

            Text(word.ipa)
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(KarteiTheme.mutedInk)

            Text(word.meaningVi)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(KarteiTheme.obsidian)
                .multilineTextAlignment(.center)

            Text(word.definitionDe)
                .font(.system(size: 12))
                .italic()
                .foregroundStyle(KarteiTheme.mutedInk)
                .multilineTextAlignment(.center)

            if revealed, let pluralDisplay = word.pluralDisplay {
                Divider().overlay(KarteiTheme.subtleBorder)
                HStack(spacing: 8) {
                    Text("Số nhiều:")
                        .font(.system(size: 12))
                        .foregroundStyle(KarteiTheme.mutedInk)
                    Text(pluralDisplay)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(KarteiTheme.pluralInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(KarteiTheme.pluralTint, in: Capsule())
                }
            }
        }
        .padding(18)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
    }

    private func optionsStack(for word: VocabWord) -> some View {
        let choices: [(Int, GrammaticalGender)] = [(1, .der), (2, .die), (3, .das)]

        return VStack(spacing: 10) {
            ForEach(choices, id: \.1) { num, gender in
                let isSelected = selectedGender == gender
                let isCorrect = word.article == gender
                let hasAnswered = selectedGender != nil

                let cardBg: Color = {
                    guard hasAnswered else { return KarteiTheme.porcelain }
                    if isCorrect { return Color(hex: 0xDCFCE7) }
                    if isSelected { return Color(hex: 0xFFE4E6) }
                    return KarteiTheme.porcelain
                }()

                let borderColor: Color = {
                    guard hasAnswered else { return KarteiTheme.subtleBorder }
                    if isCorrect { return KarteiTheme.dasInk }
                    if isSelected { return KarteiTheme.dieInk }
                    return KarteiTheme.subtleBorder
                }()

                let accent = KarteiTheme.inAppColor(for: gender == .der ? .masculine : (gender == .die ? .feminine : .neuter))

                Button {
                    guard selectedGender == nil else { return }
                    withAnimation(.spring(response: 0.25)) {
                        selectedGender = gender
                        if isCorrect {
                            streak += 1
                            correctCount += 1
                            store.reviewWord(word, remembered: true)
                        } else {
                            streak = 0
                            store.reviewWord(word, remembered: false)
                        }
                    }
                    store.speakGerman(word.spokenDisplayTitle)
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(hasAnswered && isCorrect ? KarteiTheme.dasInk : KarteiTheme.warmAlabaster)
                                .frame(width: 28, height: 28)
                            if hasAnswered && isCorrect {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                            } else if hasAnswered && isSelected {
                                Image(systemName: "xmark")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(KarteiTheme.dieInk)
                            } else {
                                Text("\(num)")
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundStyle(KarteiTheme.mutedInk)
                            }
                        }

                        Text(gender.rawValue)
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundStyle(accent)

                        Spacer()

                        Text(gender.vietnameseName)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(KarteiTheme.secondaryInk)

                        if hasAnswered && isCorrect {
                            Text("Chính xác!")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(KarteiTheme.dasInk, in: Capsule())
                        } else {
                            Text(gender.latinName)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(KarteiTheme.mutedInk)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(KarteiTheme.warmAlabaster, in: Capsule())
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(cardBg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(borderColor, lineWidth: hasAnswered && (isCorrect || isSelected) ? 2 : 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(hasAnswered)
            }
        }
    }

    private func ruleTipCard(for word: VocabWord) -> some View {
        let tip = word.genderRuleTip ?? "Ghi nhớ cụm trọn gói cùng mạo từ: „\(word.displayTitle)“ · \(word.pluralDisplay ?? "")."
        return HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 15))
                .foregroundStyle(KarteiTheme.adjInk)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text("Mẹo quy tắc giống")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.obsidian)
                Text(tip)
                    .font(.system(size: 13))
                    .foregroundStyle(KarteiTheme.secondaryInk)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KarteiTheme.softStone.opacity(0.65), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var nextQuestionButton: some View {
        Button {
            if currentIndex + 1 < questions.count {
                withAnimation(.easeOut(duration: 0.2)) {
                    currentIndex += 1
                    selectedGender = nil
                }
            } else {
                isFinished = true
            }
        } label: {
            HStack(spacing: 8) {
                Text(currentIndex + 1 < questions.count ? "Câu tiếp theo" : "Xem tổng kết")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(KarteiTheme.obsidian, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var finishedCard: some View {
        let total = max(1, questions.count)
        let accuracy = Int((Double(correctCount) / Double(total) * 100).rounded())

        return VStack(spacing: 16) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 42))
                .foregroundStyle(KarteiTheme.adjInk)

            Text("Hoàn thành lượt phản xạ!")
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(KarteiTheme.obsidian)

            Text("Đúng \(correctCount)/\(total) danh từ (\(accuracy)%) · Chuỗi cao nhất x\(streak)")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(KarteiTheme.secondaryInk)

            HStack(spacing: 12) {
                Button(action: onClose) {
                    Text("Về Hôm nay")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.obsidian)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button(action: startRound) {
                    Text("Chơi lượt mới")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(KarteiTheme.obsidian, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(24)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
    }

    private func startRound() {
        let nouns = VocabCatalog.shared.nounWords(forDeckIds: store.activeDeckIds)
        let args = CommandLine.arguments
        if args.contains("-qaQuizDeterministic"),
           let broetchen = VocabCatalog.shared.word(withId: "a1_broetchen") {
            let rest = nouns.filter { $0.id != broetchen.id }
            questions = [broetchen] + Array(rest.prefix(totalQuestions - 1))
        } else {
            questions = Array(nouns.shuffled().prefix(totalQuestions))
        }
        currentIndex = 0
        secondsRemaining = 56
        isFinished = false
        if args.contains("-qaQuizAnswered") {
            selectedGender = questions.first?.article ?? .das
            streak = 6
            correctCount = 5
        } else {
            selectedGender = nil
            streak = 0
            correctCount = 0
        }
    }
}

private extension View {
    func SpacerBeforeBottom() -> some View {
        VStack {
            Spacer(minLength: 20)
            self
            Spacer(minLength: 20)
        }
    }
}
