import SwiftUI
import UIKit

struct Goal: Codable, Identifiable {
 var id = UUID(); var name: String; var numeric: Bool; var target: Double; var period: String; var created: Int; var retired: Int? = nil
 var entries: [Int: Double] = [:]
}
struct YearData: Codable { var start: Date; func endGoal(_ g: Goal) {
 if let i = year?.goals.firstIndex(where: { $0.id == g.id }) {
 year?.goals[i].retired = max(g.created, min(364, today + ((g.entries[today] ?? 0) > 0 ? 1 : 0)))
 save()
 }
 }
 var goals: some View {
 List {
 Section { ForEach(year?.goals.filter { $0.retired == nil } ?? []) { g in goalRow(g) } } header: { Text("Manage your goals, set frequency, and track progress.").textCase(nil) }
 if let ended = year?.goals.filter({ $0.retired != nil }), !ended.isEmpty { Section("Ended goals") { ForEach(ended) { g in goalRow(g) } } }
 }.navigationTitle("Goals").toolbar { Button { editing = nil; showEditor = true } label: { Label("Add Goal", systemImage: "plus") }.disabled(today >= 364) }
 .alert("Delete goal?", isPresented: $confirmDelete, presenting: pendingDelete) { g in
 Button("Delete Goal", role: .destructive) { year?.goals.removeAll { $0.id == g.id }; save(); pendingDelete = nil }
 Button("Cancel", role: .cancel) { pendingDelete = nil }
 } message: { g in Text("Permanently delete \(g.name) and all its history? This cannot be undone.") }
 }
 func goalRow(_ g: Goal) -> some View {
 let d = max(0,min(363,today))
 let progress = metrics(g, in: (d/28*28)..<(d/28*28+28))
 return HStack(alignment: .top, spacing: 12) {
 goalSymbol(g)
 VStack(alignment: .leading, spacing: 7) {
 Text(g.name).font(.headline)
 Text(g.retired == nil ? "\(g.target.formatted()) per \(g.period)" : "Ended").font(.subheadline).foregroundStyle(.secondary)
 if progress.target > 0 { Text("Monthly goal: \(number(progress.actual)) of \(number(progress.target)) · \(percent(progress.actual/progress.target))").font(.caption).foregroundStyle(.secondary); ProgressView(value: min(1,progress.actual/progress.target)).tint(.green) }
 }
 Spacer(minLength: 4)
 Menu {
 Button { editing = g; showEditor = true } label: { Label("Edit Goal", systemImage: "pencil") }
 if g.retired == nil { Button { endGoal(g) } label: { Label("End Goal", systemImage: "pause.circle") } }
 Button(role: .destructive) { pendingDelete = g; confirmDelete = true } label: { Label("Delete Goal", systemImage: "trash") }
 } label: { Image(systemName: "ellipsis").font(.title3).frame(width: 44, height: 44).background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12)) }.accessibilityLabel("Manage \(g.name)")
 }.padding(.vertical, 6)
 }
 @State private var scope = "Month"
 func range() -> Range<Int> { let d = max(0,min(363,today)); switch scope { case "Week": return (d/7*7)..<(d/7*7+7); case "Month": let m = statsMonth ?? d/28; return (m*28)..<(m*28+28); default: return 0..<364 } }
 func metrics(_ g: Goal, in r: Range<Int>) -> (actual: Double, expected: Double, target: Double) {
 let eligible = r.filter { active(g,$0) }
 let elapsed = eligible.filter { $0 <= lastDay }
 let divisor = g.period == "day" ? 1.0 : g.period == "week" ? 7.0 : g.period == "month" ? 28.0 : 364.0
 return (Double(elapsed.filter { (g.entries[$0] ?? 0) > 0 }.count), Double(elapsed.count)*g.target/divisor, Double(eligible.count)*g.target/divisor)
 }
 func number(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...2))) }
 func percent(_ value: Double) -> String { value.formatted(.percent.precision(.fractionLength(0))) }
 var stats: some View {
 List {
 Picker("Period", selection: $scope) { ForEach(["Week","Month","Year"],id:\.self) { Text($0) } }.pickerStyle(.segmented)
 if scope == "Month" { Picker("Month", selection: Binding(get: { statsMonth ?? max(0,min(363,today))/28 }, set: { statsMonth = $0 })) { ForEach(0..<13) { Text("Month \($0+1)").tag($0) } } }
 ForEach(year?.goals ?? []) { g in
 let m = metrics(g, in: range())
 if m.target > 0 { statsRow(g, actual: m.actual, expected: m.expected, target: m.target) }
 }
 }.navigationTitle("Statistics")
 }
 func statsRow(_ g: Goal, actual: Double, expected: Double, target: Double) -> some View {
 let pace = expected > 0 ? actual/expected : 0
 let status = expected == 0 ? "Not started" : abs(pace-1) < 0.000001 ? "On track" : pace > 1 ? "Ahead of target" : "Behind target"
 let color: Color = expected == 0 ? .secondary : pace >= 1 ? .green : .orange
 let periodLabel = scope == "Month" ? "Monthly" : scope == "Week" ? "Weekly" : "Yearly"
 return HStack(alignment: .top, spacing: 12) {
 goalSymbol(g)
 VStack(alignment: .leading, spacing: 9) {
 HStack(alignment: .top) {
 VStack(alignment: .leading, spacing: 5) { Text(g.name).font(.headline); Text("\(number(actual)) of \(number(expected)) expected").font(.subheadline).foregroundStyle(.secondary) }
 Spacer(minLength: 4)
 VStack(alignment: .trailing, spacing: 4) { Text(expected > 0 ? percent(pace) : "—").font(.title2.bold()).foregroundStyle(color); Text(status).font(.caption).foregroundStyle(color) }
 }
 ProgressView(value: min(1,pace)).tint(color)
 Text("\(periodLabel) goal: \(number(actual)) of \(number(target)) · \(percent(actual/target)) complete").font(.caption).foregroundStyle(.secondary)
 }
 }.padding(.vertical, 8)
 }
 var settings: some View { Form { Section("Appearance") { Picker("Theme", selection:$theme) { ForEach(["System","Light","Dark"],id:\.self) { Text($0) } } }; Section("Account") { Text("Local prototype — no sign-in or cloud sync yet.") }; Section("Your year") { if let y = year { Text(y.start,style:.date) }; Text("364 tracking days. Remaining days before the next anniversary are reflection days.") }; Section { Text("364 — Every Day Your Way") } }.navigationTitle("Profile") }
}
struct GoalEditor: View {
 @Environment(\.dismiss) var dismiss
 @State var draft: Goal
 @FocusState private var editorField: Int?
 let onSave: (Goal)->Void
 init(goal: Goal?, day: Int, onSave: @escaping (Goal)->Void) { _draft = State(initialValue: goal ?? Goal(name:"",numeric:false,target:1,period:"day",created:day)); self.onSave = onSave }
 var body: some View { NavigationStack { Form { TextField("Goal name",text:$draft.name).focused($editorField, equals: 0).submitLabel(.done).onSubmit { editorField = nil }; Picker("Target period",selection:$draft.period) { ForEach(["day","week","month","year"],id:\.self) { Text($0.capitalized) } }; TextField("Target amount",value:$draft.target,format:.number).keyboardType(.decimalPad).focused($editorField, equals: 1); Text("You can record progress on any active goal each day, regardless of its target period. Missing a day does not prevent later check-ins.").font(.caption).foregroundStyle(.secondary); Text("Changing a target recalculates historical statistics in this prototype.").font(.caption) }.scrollDismissesKeyboard(.interactively).safeAreaInset(edge: .bottom) { if editorField != nil { Button("Hide keyboard") { editorField = nil }.buttonStyle(.borderedProminent).frame(maxWidth: .infinity).padding(8).background(.regularMaterial) } }.navigationTitle("Goal").toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { editorField = nil } }; ToolbarItem(placement:.cancellationAction) { Button("Cancel") { dismiss() } }; ToolbarItem(placement:.confirmationAction) { Button("Save") { draft.name = draft.name.trimmingCharacters(in:.whitespacesAndNewlines); onSave(draft); dismiss() }.disabled(draft.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || !draft.target.isFinite || draft.target <= 0 || (draft.target.rounded() != draft.target || draft.target > (draft.period == "day" ? 1 : draft.period == "week" ? 7 : draft.period == "month" ? 28 : 364))) } } } }
}
