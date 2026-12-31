import SwiftUI

struct HomeView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let level = model.currentLevel

        ZStack {
            GardenBackground(imageName: "bg_home")

            VStack(spacing: 14) {
                HStack {
                    coinChip
                    Spacer()
                    AssetIconButton(imageName: "btn_settings", label: "Settings", size: 50) {
                        model.showSettings = true
                    }
                }

                Spacer(minLength: 4)

                logo

                dailyCard

                Spacer()

                playButton(level: level)

                Button {
                    model.route = .levels
                } label: {
                    HStack(spacing: 8) {
                        Text("Level Select")
                            .font(Theme.displayFont(18))
                        Image(systemName: "chevron.right")
                            .font(.headline.weight(.semibold))
                    }
                    .foregroundStyle(Theme.ivory)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background {
                        Capsule()
                            .fill(Theme.walnut)
                            .overlay {
                                Capsule().stroke(Theme.gold, lineWidth: 2)
                            }
                            .shadow(color: .black.opacity(0.28), radius: 8, y: 4)
                    }
                }
                .accessibilityLabel("Level Select")
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)
            .padding(.bottom, 18)
        }
    }

    private var logo: some View {
        Group {
            if let image = AssetLookup.image(named: "logo_title") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .shadow(color: .black.opacity(0.28), radius: 10, y: 4)
                    .accessibilityLabel("Sakura Mahjong: Zen Garden")
            } else {
                VStack(spacing: 4) {
                    Text("SAKURA MAHJONG")
                        .font(Theme.displayFont(28))
                    Text("Zen Garden")
                        .font(Theme.displayFont(16, weight: .regular))
                }
                .foregroundStyle(Theme.gold)
            }
        }
    }

    private var coinChip: some View {
        HStack(spacing: 6) {
            if let image = AssetLookup.image(named: "coin_icon") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
            }
            Text("\(model.progress.coins)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 14)
        .frame(minWidth: 92)
        .frame(height: 50)
        .background { HUDPill() }
        .accessibilityLabel("\(model.progress.coins) coins")
    }

    private var dailyCard: some View {
        let daily = model.dailyLevel
        let done = model.progress.daily.completed
        return Button {
            model.startDaily()
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Theme.walnut.opacity(0.12))
                        .frame(width: 54, height: 54)
                    Image(systemName: done ? "checkmark.seal.fill" : "sun.horizon.fill")
                        .font(.title2)
                        .foregroundStyle(done ? Theme.jade : Theme.sakura)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(done ? "Daily cleared" : "Daily Challenge")
                        .font(Theme.displayFont(18))
                        .foregroundStyle(Theme.ink)
                    Text(daily.difficulty.label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.difficultyColor(daily.difficulty))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(done ? "Next board" : "Resets in")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.ink.opacity(0.62))
                    Text(DailyChallenge.formattedCountdown(now: model.now))
                        .font(.system(.title3, design: .serif).monospacedDigit().weight(.semibold))
                        .foregroundStyle(Theme.walnut)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 22)
            .background {
                if let image = AssetLookup.image(named: "panel_bg") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Theme.ivory.opacity(0.92))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.16), radius: 10, y: 4)
        }
        .disabled(done)
    }

    private func playButton(level: LevelDefinition) -> some View {
        Button {
            model.startCampaignLevel()
        } label: {
            ZStack {
                if let image = AssetLookup.image(named: "btn_play") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 92)
                } else {
                    Capsule().fill(Theme.jade).frame(height: 72)
                }
                VStack(spacing: 2) {
                    Text("Level \(level.number)")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text(level.difficulty.label)
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(Theme.ivory)
                .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityLabel("Play level \(level.number), \(level.difficulty.label)")
    }
}
