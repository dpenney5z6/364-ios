import SwiftUI
import UIKit

struct Goal: Codable, Identifiable {
 var id = UUID(); var name: String; var numeric: Bool; var target: Double; var period: String; var created: Int; var retired: Int? = nil
 var entries: [Int: Double] = [:]
}
struct YearData: Codable { var start: Date; var goals: [Goal] = [] }
@main struct App364: App { var body: some Scene { WindowGroup { MainView() } } }
struct MainView: View {
 @AppStorage("364.data") private var stored = Data()
 @AppStorage("364.theme") private var theme = "Dark"
 @State private var year: YearData? = nil
 @State private var start = Calendar.current.startOfDay(for: Date())
 @State private var day = 0
 @State private var month = 0
 @State private var tab = 0
 @FocusState private var checkInKeyboard: UUID?
 @State private var editing: Goal? = nil
 @State private var showEditor = false
 let cal = Calendar.current
 var today: Int { guard let y = year else { return 0 }; return cal.dateComponents([.day], from: y.start, to: cal.startOfDay(for: Date())).day ?? 0 }
 var lastDay: Int { min(363, today) }
 func save() { if let y = year, let data = try? JSONEncoder().encode(y) { stored = data } }
 func begin(_ date: Date) { year = YearData(start: cal.startOfDay(for: date)); day = max(0,min(363,today)); month = day / 28; save() }
 var body: some View {
 Group { if year == nil { onboarding } else { TabView(selection: $tab) {
 NavigationStack { daily }.tabItem { Label("Today", systemImage: "checkmark.circle") }.tag(0)
 NavigationStack { calendar }.tabItem { Label("Calendar", systemImage: "calendar") }.tag(1)
 NavigationStack { goals }.tabItem { Label("Goals", systemImage: "target") }.tag(2)
 NavigationStack { stats }.tabItem { Label("Stats", systemImage: "chart.bar") }.tag(3)
 NavigationStack { settings }.tabItem { Label("Profile", systemImage: "person.crop.circle") }.tag(4)
 } } }.tint(.green).preferredColorScheme(theme == "Dark" ? .dark : theme == "Light" ? .light : nil)
 .onAppear { if year == nil, let decoded = try? JSONDecoder().decode(YearData.self, from: stored) { year = decoded; day = max(0,min(363,today)); month = day / 28 } }
 .sheet(isPresented: $showEditor) { GoalEditor(goal: editing, day: max(0,min(363,today))) { g in if let i = year?.goals.firstIndex(where: {$0.id == g.id}) { year?.goals[i] = g } else { year?.goals.append(g) }; save() }.preferredColorScheme(theme == "Dark" ? .dark : theme == "Light" ? .light : nil) }
 }
 var onboarding: some View { VStack(spacing: 22) { Spacer(); Text("364").font(.system(size: 100, weight: .black)); Text("Every Day Your Way").font(.title2); Text("13 months. 52 weeks. Your goals.").foregroundStyle(.secondary); Button("Start January 1") { begin(cal.dateInterval(of: .year, for: Date())!.start) }.buttonStyle(.borderedProminent); Button("Start today") { begin(Date()) }.buttonStyle(.bordered); DatePicker("Choose your own start", selection: $start, displayedComponents: .date); Button("Use selected date") { begin(start) }; Spacer() }.padding() }
 func active(_ g: Goal, _ d: Int) -> Bool { d >= g.created && d < (g.retired ?? 364) }
 var daily: some View { List { Section { HStack { Button { day = max(0,day-1) } label: { Image(systemName:"chevron.left") }.disabled(day == 0); Spacer(); VStack { Text("Month \(day/28+1) · Day \(day%28+1)").font(.headline); if let y = year, let date = cal.date(byAdding: .day, value: day, to: y.start) { Text(date, style: .date).font(.caption) } }; Spacer(); Button { day = min(363,day+1) } label: { Image(systemName:"chevron.right") }.disabled(day == 363) }; if day > lastDay { Text("Future day — tracking opens on this date.").foregroundStyle(.secondary) }; if today >= 364 { Text("Your tracking year is complete. Review your results in Stats.") } }
 let activeGoals = year?.goals.filter { active($0, day) } ?? []
 ForEach(activeGoals) { g in
 Toggle(isOn: Binding(get: { (year?.goals.first(where: { $0.id == g.id })?.entries[day] ?? 0) > 0 }, set: { completed in
 withAnimation(.easeInOut(duration: 0.2)) { setEntry(g.id, completed ? 1 : 0) }
 if completed { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
 })) {
 VStack(alignment: .leading) { Text(g.name); Text("\(g.target.formatted()) per \(g.period)").font(.caption).foregroundStyle(.secondary) }
 }.toggleStyle(.switch).tint(.green).disabled(day > lastDay)
 }
 Button("Add a goal") { editing = nil; showEditor = true }.disabled(today >= 364)
 if !activeGoals.isEmpty {
 Section {
 let completedCount = activeGoals.filter { ($0.entries[day] ?? 0) > 0 }.count
 VStack(alignment: .leading, spacing: 10) {
 HStack { Text("Daily progress"); Spacer(); Text("\(completedCount) of \(activeGoals.count) completed").foregroundStyle(Color.green) }.font(.subheadline)
 ProgressView(value: Double(completedCount), total: Double(activeGoals.count)).tint(.green)
 }.padding(.vertical, 4)
 }
 }
 }.scrollDismissesKeyboard(.interactively).safeAreaInset(edge: .bottom) { if checkInKeyboard != nil { Button { checkInKeyboard = nil; save() } label: { Label("Hide keyboard", systemImage: "keyboard.chevron.compact.down").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).padding(8).background(.regularMaterial) } }.navigationTitle("364").toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Done") { checkInKeyboard = nil; save(); month = day / 28; tab = 1 }.fontWeight(.semibold) }; ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { checkInKeyboard = nil; save() } } } }
 func setEntry(_ id: UUID, _ value: Double) { guard day <= lastDay, value.isFinite, let i = year?.goals.firstIndex(where: {$0.id == id}) else { return }; year?.goals[i].entries[day] = value; save() }
 var calendar: some View { ScrollView { VStack(spacing: 20) { Picker("Month", selection: $month) { ForEach(0..<13) { Text("Month \($0+1)").tag($0) } }.pickerStyle(.menu); LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 10) { ForEach(0..<28) { n in let d = month*28+n; Button { day = d; tab = 0 } label: { VStack { Text("\(n+1)").font(.headline); let gs = year?.goals.filter { active($0,d) } ?? []; Text("\(gs.filter { ($0.entries[d] ?? 0) > 0 }.count)/\(gs.count)").font(.caption2) }.frame(maxWidth:.infinity,minHeight:48).background(d == today ? Color.green.opacity(0.25) : Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius:8)) }.buttonStyle(.plain) } }; Text("Each row is one seven-day tracking week.").font(.caption).foregroundStyle(.secondary) }.padding() }.navigationTitle("Calendar") }
 var goals: some View { List { ForEach(year?.goals ?? []) { g in Button { editing = g; showEditor = true } label: { VStack(alignment:.leading) { Text(g.name); Text(g.retired == nil ? "\(g.target.formatted()) per \(g.period)" : "Archived").font(.caption).foregroundStyle(.secondary) } }.swipeActions { if g.retired == nil { Button("Archive") { if let i = year?.goals.firstIndex(where: {$0.id == g.id}) { year?.goals[i].retired = max(0,min(364,today+1)); save() } }.tint(.orange) } } } }.navigationTitle("Goals").toolbar { Button { editing = nil; showEditor = true } label: { Image(systemName:"plus") }.disabled(today >= 364) } }
 @State private var scope = "Year"
 func range() -> Range<Int> { let d = max(0,min(363,today)); switch scope { case "Week": return (d/7*7)..<(d/7*7+7); case "Month": return (month*28)..<(month*28+28); default: return 0..<364 } }
 var stats: some View { List { Picker("Period", selection: $scope) { ForEach(["Week","Month","Year"],id:\.self) { Text($0) } }.pickerStyle(.segmented); if scope == "Month" { Picker("Month", selection: $month) { ForEach(0..<13) { Text("Month \($0+1)").tag($0) } } }; ForEach(year?.goals ?? []) { g in let r = range(); let eligible = r.filter { active(g,$0) }; let divisor = g.period == "day" ? 1.0 : g.period == "week" ? 7.0 : g.period == "month" ? 28.0 : 364.0; let target = Double(eligible.count)*g.target/divisor; let actual = eligible.filter {$0 <= lastDay}.reduce(0.0) { $0 + ((g.entries[$1] ?? 0) > 0 ? 1.0 : 0.0) }; let expected = Double(eligible.filter {$0 <= lastDay}.count)*g.target/divisor; if target > 0 { VStack(alignment:.leading,spacing:8) { Text(g.name).font(.headline); Text("\(actual.formatted()) / \(target.formatted(.number.precision(.fractionLength(0...2)))) · \((actual/target).formatted(.percent.precision(.fractionLength(0))))"); ProgressView(value:min(1,actual/target)); Text("Expected by now: \(expected.formatted(.number.precision(.fractionLength(0...2))))").font(.caption).foregroundStyle(.secondary) } } } }.navigationTitle("Statistics") }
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
