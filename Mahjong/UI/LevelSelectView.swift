import SwiftUI

struct LevelSelectView: View {
    @ObservedObject var model: AppModel
    @State private var chapter = 1

    private let columns = [GridItem(.adaptive(minimum: 64), spacing: 8)]

    var body: some View {
        ZStack {
            GardenBackground(imageName: "bg_home")
            VStack(spacing: 10) {
                header
                chapterBar
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(LevelCatalog.levels(in: chapter)) { level in
                                levelButton(level)
                                    .id(level.number)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 16)
                    }
                    .onChange(of: chapter) { _, _ in
                        scrollToCurrent(proxy)
                    }
                    .onAppear {
                        chapter = LevelCatalog.chapter(for: model.progress.currentLevel)
                        scrollToCurrent(proxy)
                    }
                }
            }
            .padding(.top, 8)
        }
    }

    private var header: some View {
        HStack {
            AssetIconButton(imageName: "btn_back", label: "Home", size: 50) {
                model.route = .home
            }
            Spacer()
            Text("Levels")
                .font(Theme.displayFont(22))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 18)
                .frame(height: 50)
                .background { HUDPill() }
            Spacer()
            HStack(spacing: 6) {
                if let image = AssetLookup.image(named: "coin_icon") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                }
                Text("\(model.progress.coins)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(Theme.ink)
            }
            .padding(.horizontal, 12)
            .frame(minWidth: 92)
            .frame(height: 50)
            .background { HUDPill() }
        }
        .padding(.horizontal, 16)
    }

    private var chapterBar: some View {
        VStack(spacing: 8) {
            HStack {
                Button {
                    chapter = max(1, chapter - 1)
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 36, height: 36)
                }
                .disabled(chapter <= 1)

                VStack(spacing: 2) {
                    Text("Chapter \(chapter) of \(LevelCatalog.chapterCount)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.walnut)
                    Text(LevelCatalog.chapterTitle(chapter))
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                }
                .frame(maxWidth: .infinity)

                Button {
                    chapter = min(LevelCatalog.chapterCount, chapter + 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 36, height: 36)
                }
                .disabled(chapter >= LevelCatalog.chapterCount)
            }
            .foregroundStyle(Theme.ink)

            HStack {
                Text(chapterProgress)
                    .font(.caption)
                    .foregroundStyle(Theme.ink.opacity(0.8))
                Spacer()
                Button("Jump to current") {
                    chapter = LevelCatalog.chapter(for: model.progress.currentLevel)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.ivory)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Theme.walnut, in: Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background { HUDPill().opacity(0.92) }
        .padding(.horizontal, 12)
    }

    private var chapterProgress: String {
        let levels = LevelCatalog.levels(in: chapter)
        let cleared = levels.filter { model.progress.stars(for: $0.number) > 0 }.count
        let stars = levels.reduce(0) { $0 + model.progress.stars(for: $1.number) }
        return "\(cleared)/\(levels.count) cleared · \(stars) stars"
    }

    private func levelButton(_ level: LevelDefinition) -> some View {
        let locked = level.number > model.progress.highestUnlocked
        let current = level.number == model.progress.currentLevel
        let stars = model.progress.stars(for: level.number)
        return Button {
            model.startCampaignLevel(level.number)
        } label: {
            VStack(spacing: 3) {
                Text("\(level.number)")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                HStack(spacing: 1) {
                    ForEach(0..<3, id: \.self) { index in
                        starIcon(filled: index < stars)
                    }
                }
                Text(level.pace == .spike ? "Spike" : level.difficulty.label)
                    .font(.system(size: 8, weight: .semibold))
            }
            .foregroundStyle(locked ? Theme.ivory.opacity(0.45) : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(
                locked ? Color.black.opacity(0.22) : Theme.ivory.opacity(0.88),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay {
                if current && !locked {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.gold, lineWidth: 2)
                }
            }
        }
        .disabled(locked)
        .accessibilityLabel("Level \(level.number), \(level.difficulty.label)")
    }

    private func starIcon(filled: Bool) -> some View {
        let name = filled ? "star_full" : "star_empty"
        return Group {
            if let image = AssetLookup.image(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 10, height: 10)
            } else {
                Text(filled ? "★" : "☆")
                    .font(.system(size: 8))
            }
        }
    }

    private func scrollToCurrent(_ proxy: ScrollViewProxy) {
        let current = model.progress.currentLevel
        guard LevelCatalog.chapter(for: current) == chapter else { return }
        DispatchQueue.main.async {
            proxy.scrollTo(current, anchor: .center)
        }
    }
}
