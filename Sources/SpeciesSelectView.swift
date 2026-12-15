import SwiftUI

struct SpeciesSelectView: View {
    var onPick: (PetSpecies) -> Void

    @State private var selected: PetSpecies = .coal
    @State private var appeared = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        ZStack {
            StageBackground()

            VStack(spacing: 0) {
                header
                    .padding(.top, 34)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(PetSpecies.allCases) { sp in
                        card(sp)
                    }
                }
                .padding(.top, 26)
                .padding(.horizontal, 20)
                .opacity(appeared ? 1 : 0)

                Spacer(minLength: 12)

                confirmButton
                    .padding(.horizontal, 22)
                    .padding(.bottom, 34)
                    .opacity(appeared ? 1 : 0)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.55)) {
                appeared = true
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("门口蹲了一只…")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.42))
            Text("你要养哪个？")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
    }

    private func card(_ sp: PetSpecies) -> some View {
        let isOn = selected == sp
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selected = sp
            }
            Haptics.tap(strong: false)
        } label: {
            VStack(spacing: 6) {
                PetFigure(
                    species: sp,
                    expression: isOn ? .happy : .normal,
                    stage: 0,
                    size: 96,
                    animated: isOn
                )
                .frame(height: 104)

                Text(sp.displayName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white.opacity(isOn ? 0.95 : 0.7))

                Text(sp.tagline)
                    .font(.system(size: 10.5))
                    .foregroundColor(.white.opacity(0.35))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(height: 28, alignment: .top)
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isOn ? sp.accent.opacity(0.10) : Color.white.opacity(0.035))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(
                                isOn ? sp.accent.opacity(0.55) : Color.white.opacity(0.07),
                                lineWidth: isOn ? 1.4 : 0.8
                            )
                    )
            )
            .scaleEffect(isOn ? 1.02 : 1.0)
        }
        .buttonStyle(PressStyle())
    }

    private var confirmButton: some View {
        Button {
            Haptics.success()
            onPick(selected)
        } label: {
            HStack(spacing: 8) {
                Text("就养它了")
                    .font(.system(size: 16, weight: .semibold))
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .bold))
            }
            .foregroundColor(Color(hex: 0x0B0B0F))
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [selected.accent, selected.accent.opacity(0.75)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: selected.accent.opacity(0.35), radius: 14, y: 6)
            )
        }
        .buttonStyle(PressStyle())
    }
}
