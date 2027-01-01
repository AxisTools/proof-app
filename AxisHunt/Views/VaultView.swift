import SwiftUI

struct VaultView: View {
    @EnvironmentObject var store: Store
    @State private var filter: UnitClass?
    @State private var selected: RogueUnit?

    private var units: [RogueUnit] {
        Catalog.all.filter { filter == nil || $0.unitClass == filter || (filter == .glitch && $0.unitClass == .surge) }
    }
    private var capturedKinds: Int { store.state.caught.filter { $0.value.count > 0 }.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("AXIS HUNT").font(.caption.monospaced()).foregroundStyle(Design.secondary)
                HStack {
                    Text("Vault").font(.largeTitle.weight(.bold))
                    Text("\(capturedKinds) / \(Catalog.all.count) Captured")
                        .font(.caption).padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Design.card, in: Capsule())
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        pill("All", nil); pill("Glitch", .glitch); pill("Signal", .signal); pill("Apex", .apex)
                    }
                }
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    ForEach(units) { unit in card(unit).onTapGesture { selected = unit } }
                }
            }
            .padding()
        }
        .background(Design.background)
        .sheet(item: $selected) { unit in UnitDetailView(unit: unit) }
    }

    private func pill(_ label: String, _ value: UnitClass?) -> some View {
        Button { withAnimation { filter = value } } label: {
            Text(label).font(.subheadline.weight(.medium))
                .padding(.horizontal, 18).padding(.vertical, 9)
                .background(filter == value ? Color.white : Design.card, in: Capsule())
                .foregroundStyle(filter == value ? .black : .white)
                .overlay(Capsule().stroke(Design.border))
        }
    }

    private func card(_ unit: RogueUnit) -> some View {
        let record = store.state.caught[unit.id]
        let caught = (record?.count ?? 0) > 0
        return VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(Color.black)
                if caught {
                    if UIImage(named: unit.imageName) != nil {
                        Image(unit.imageName).resizable().scaledToFill()
                    } else {
                        Image(systemName: unit.unitClass.symbol)
                            .font(.system(size: 54, weight: .thin))
                            .foregroundStyle(unit.unitClass.color)
                            .shadow(color: unit.unitClass.color, radius: 14)
                    }
                } else {
                    Image(systemName: "lock").font(.system(size: 34, weight: .thin))
                        .foregroundStyle(Color.white.opacity(0.25))
                }
            }
            .frame(height: 110).clipShape(RoundedRectangle(cornerRadius: 16))
            HStack {
                Text(unit.id).font(.headline).foregroundStyle(caught ? .white : Design.secondary)
                Spacer()
                Text(unit.unitClass.label).font(.caption2.weight(.bold))
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .overlay(Capsule().stroke(unit.unitClass.color))
                    .foregroundStyle(unit.unitClass.color)
            }
            Text(caught ? "\(unit.name) • \(unit.rarity) • ×\(record?.count ?? 0)" : "Locked")
                .font(.caption).foregroundStyle(Design.secondary)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule().fill(unit.unitClass.color)
                        .frame(width: geo.size.width * min(1, Double(record?.xp ?? 0) / 500))
                }
            }
            .frame(height: 5)
        }
        .padding(14)
        .background(Design.card, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Design.border))
    }
}

struct UnitDetailView: View {
    let unit: RogueUnit
    @EnvironmentObject var store: Store
    var body: some View {
        let record = store.state.caught[unit.id]
        let caught = (record?.count ?? 0) > 0
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if caught, UIImage(named: unit.imageName) != nil {
                    Image(unit.imageName).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                }
                HStack {
                    Text(unit.id).font(.largeTitle.weight(.bold))
                    Spacer()
                    Text(unit.unitClass.label).font(.caption.weight(.bold))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .overlay(Capsule().stroke(unit.unitClass.color))
                        .foregroundStyle(unit.unitClass.color)
                }
                Text("\(unit.name) • \(unit.rarity)").foregroundStyle(Design.secondary)
                detailRow("Threat", unit.threatLevel)
                detailRow("Ability", caught ? unit.displayAbility : "???")
                detailRow("Caught", "×\(record?.count ?? 0)")
                Text(caught ? unit.displayLore : "Contain this unit to unlock its file.")
                    .font(.body).foregroundStyle(.white.opacity(0.85))
            }.padding()
        }
        .background(Design.background)
        .presentationDetents([.medium, .large])
    }
    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack { Text(label).foregroundStyle(Design.secondary); Spacer(); Text(value).fontWeight(.semibold) }
            .padding().background(Design.card, in: RoundedRectangle(cornerRadius: 14))
    }
}
