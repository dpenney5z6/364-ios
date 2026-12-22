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
 @AppStorage("364.welcomeSeen") private var welcomeSeen = false
 @State private var showAbout = false
 @AppStorage("364.theme") private var theme = "Dark"
 @State private var year: YearData? = nil
 @State private var start = Calendar.current.startOfDay(for: Date())
 @State private var day = 0
 @State private var month = 0
 @State private var tab = 0
 @FocusState private var checkInKeyboard: UUID?
 @State private var editing: Goal? = nil
 @State private var showEditor = false
 @State private var confirmDelete = false
 @State private var pendingDelete: Goal?
 @State private var statsMonth: Int?
 func goalSymbol(_ g: Goal) -> some View { Image(systemName: "target").foregroundStyle(Color.green).frame(width: 30) }
 let cal = Calendar.current
 var today: Int { guard let y = year else { return 0 }; return cal.dateComponents([.day], from: y.start, to: cal.startOfDay(for: Date())).day ?? 0 }
 var lastDay: Int { min(363, today) }
 func save() { if let y = year, let data = try? JSONEncoder().encode(y) { stored = data } }
 func begin(_ date: Date) { year = YearData(start: cal.startOfDay(for: date)); day = max(0,min(363,today)); month = day / 28; save() }
 var body: some View {
 Group { if !welcomeSeen && year == nil && stored.isEmpty { Welcome364(firstVisit: true) { welcomeSeen = true } } else if year == nil { onboarding } else { TabView(selection: $tab) {
 NavigationStack { daily }.tabItem { Label("Today", systemImage: "checkmark.circle") }.tag(0)
 NavigationStack { calendar }.tabItem { Label("Calendar", systemImage: "calendar") }.tag(1)
 NavigationStack { goals }.tabItem { Label("Goals", systemImage: "target") }.tag(2)
 NavigationStack { stats }.tabItem { Label("Stats", systemImage: "chart.bar") }.tag(3)
 NavigationStack { settings }.tabItem { Label("Profile", systemImage: "person.crop.circle") }.tag(4)
 } } }.tint(.green).preferredColorScheme(theme == "Dark" ? .dark : theme == "Light" ? .light : nil)
 .onAppear { if year == nil, let decoded = try? JSONDecoder().decode(YearData.self, from: stored) { year = decoded; welcomeSeen = true; day = max(0,min(363,today)); month = day / 28 } }
 .fullScreenCover(isPresented: $showAbout) { Welcome364(firstVisit: false) { showAbout = false } }
 .sheet(isPresented: $showEditor) { GoalEditor(goal: editing, day: max(0,min(363,today))) { g in if let i = year?.goals.firstIndex(where: {$0.id == g.id}) { year?.goals[i] = g } else { year?.goals.append(g) }; save() }.preferredColorScheme(theme == "Dark" ? .dark : theme == "Light" ? .light : nil) }
 }
 var brandHeader: some View {
 Button { checkInKeyboard = nil; showAbout = true } label: {
 HStack(spacing: 5) { Text("364").font(.title2.bold()).foregroundStyle(Color.green); Text("Build You").font(.subheadline.weight(.semibold)).foregroundStyle(Color.primary) }
 }.buttonStyle(.plain).fixedSize().accessibilityLabel("364 Build You, About 364")
 }
 var onboarding: some View { VStack(spacing: 22) { Spacer(); Text("364").font(.system(size: 100, weight: .black)); Text("Build You").font(.title2); Text("Choose your tracking year start date.").foregroundStyle(.secondary); Button("Start January 1") { begin(cal.dateInterval(of: .year, for: Date())!.start) }.buttonStyle(.borderedProminent); Button("Start today") { begin(Date()) }.buttonStyle(.bordered); DatePicker("Choose your own start", selection: $start, displayedComponents: .date); Button("Use selected date") { begin(start) }; Spacer() }.padding() }
 func active(_ g: Goal, _ d: Int) -> Bool { d >= g.created && d < (g.retired ?? 364) }
 var daily: some View { List { Section { HStack { Button { day = max(0,day-1) } label: { Image(systemName:"chevron.left") }.buttonStyle(.borderless).accessibilityLabel("Previous day").disabled(day == 0); Spacer(); VStack { Text("Month \(day/28+1) · Day \(day%28+1)").font(.headline); if let y = year, let date = cal.date(byAdding: .day, value: day, to: y.start) { Text(date, style: .date).font(.caption) } }; Spacer(); Button { day = min(363,day+1) } label: { Image(systemName:"chevron.right") }.buttonStyle(.borderless).accessibilityLabel("Next day").disabled(day == 363) }; if day > lastDay { Text("Future day — tracking opens on this date.").foregroundStyle(.secondary) }; if today >= 364 { Text("Your tracking year is complete. Review your results in Stats.") } }
 Text("What have you done today?").font(.headline)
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
 ProgressView(value: Double(completedCount), total: Double(activeGoals.count)).tint(completedCount == activeGoals.count ? .green : .orange)
 }.padding(.vertical, 4)
 }
 }
 }.scrollDismissesKeyboard(.interactively).safeAreaInset(edge: .bottom) { if checkInKeyboard != nil { Button { checkInKeyboard = nil; save() } label: { Label("Hide keyboard", systemImage: "keyboard.chevron.compact.down").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).padding(8).background(.regularMaterial) } }.navigationTitle("Today").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .principal) { brandHeader }; ToolbarItem(placement: .navigationBarTrailing) { Button("Done") { checkInKeyboard = nil; save(); month = day / 28; tab = 1 }.fontWeight(.semibold) }; ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { checkInKeyboard = nil; save() } } } }
 func setEntry(_ id: UUID, _ value: Double) { guard day <= lastDay, value.isFinite, let i = year?.goals.firstIndex(where: {$0.id == id}) else { return }; year?.goals[i].entries[day] = value; save() }
 var calendar: some View { ScrollView { VStack(spacing: 20) { Picker("Month", selection: $month) { ForEach(0..<13) { Text("Month \($0+1)").tag($0) } }.pickerStyle(.menu); LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 10) { ForEach(0..<28) { n in let d = month*28+n; Button { day = d; tab = 0 } label: { VStack { Text("\(n+1)").font(.headline); let gs = year?.goals.filter { active($0,d) } ?? []; Text("\(gs.filter { ($0.entries[d] ?? 0) > 0 }.count)/\(gs.count)").font(.caption2) }.frame(maxWidth:.infinity,minHeight:48).background(dayColor(d), in: RoundedRectangle(cornerRadius:8)) }.overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(d == today ? Color.primary : Color.clear, lineWidth: 2)).buttonStyle(.plain) } }; Text("Green: all goals · Orange: partial · Gray: none").font(.caption).foregroundStyle(.secondary); Text("Each row is one seven-day tracking week.").font(.caption).foregroundStyle(.secondary) }.padding() }.navigationTitle("Calendar").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .principal) { brandHeader } } }
 func dailyCounts(_ d: Int) -> (done: Int, total: Int) {
 let gs = year?.goals.filter { active($0, d) } ?? []
 return (gs.filter { ($0.entries[d] ?? 0) > 0 }.count, gs.count)
 }
 func perfect(_ d: Int) -> Bool {
 let c = dailyCounts(d)
 return d >= 0 && d <= lastDay && c.total > 0 && c.done == c.total
 }
 func dayColor(_ d: Int) -> Color {
 let c = dailyCounts(d)
 if d > lastDay || c.total == 0 { return Color.secondary.opacity(0.08) }
 if perfect(d) { return Color.green.opacity(0.55) }
 return c.done > 0 ? Color.orange.opacity(0.45) : Color.secondary.opacity(0.22)
 }
 var streaks: (current: Int, longest: Int) {
 guard lastDay >= 0 else { return (0, 0) }
 var run = 0; var longest = 0
 for d in 0...lastDay {
 if perfect(d) { run += 1; longest = max(longest, run) }
 else if d != today { run = 0 }
 }
 return (run, longest)
 }
 var perfectSummary: some View {
 let d = max(0, min(363, today))
 let m = d / 28 * 28
 return Section("Perfect days") {
 LabeledContent("Current streak", value: String(streaks.current))
 LabeledContent("Longest streak", value: String(streaks.longest))
 LabeledContent("This month", value: String((m..<(m+28)).filter { perfect($0) }.count))
 LabeledContent("This year", value: String((0..<364).filter { perfect($0) }.count))
 }
 }
 func endGoal(_ g: Goal) {
 if let i = year?.goals.firstIndex(where: { $0.id == g.id }) {
 year?.goals[i].retired = max(g.created, min(364, today + 1))
 save()
 }
 }
 var goals: some View {
 List {
 Section { ForEach(year?.goals.filter { $0.retired == nil } ?? []) { g in goalRow(g) } } header: { Text("Manage your goals, set frequency, and track progress.").textCase(nil) }
 if let ended = year?.goals.filter({ $0.retired != nil }), !ended.isEmpty { Section("Ended goals") { ForEach(ended) { g in goalRow(g) } } }
 }.navigationTitle("Goals").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .principal) { brandHeader } }.toolbar { Button { editing = nil; showEditor = true } label: { Label("Add Goal", systemImage: "plus") }.disabled(today >= 364) }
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
 if progress.target > 0 {
 let pace = progress.expected > 0 ? progress.actual / progress.expected : 0
 let color: Color = progress.expected == 0 ? .secondary : pace >= 1 ? .green : .orange
 Text("Target to date: \(number(progress.actual)) of \(number(progress.expected)) · \(progress.expected > 0 ? percent(pace) : "—")").font(.caption).foregroundStyle(color)
 ProgressView(value: min(1, pace)).tint(color)
 Text("Monthly goal: \(number(progress.actual)) of \(number(progress.target)) · \(percent(progress.actual/progress.target)) complete").font(.caption).foregroundStyle(.secondary)
 }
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
 return (Double(elapsed.filter { (g.entries[$0] ?? 0) > 0 }.count), Double(elapsed.count)*g.target/divisor, Double(r.count)*g.target/divisor)
 }
 func number(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...2))) }
 func percent(_ value: Double) -> String { value.formatted(.percent.precision(.fractionLength(0))) }
 var stats: some View {
 List {
 Picker("Period", selection: $scope) { ForEach(["Week","Month","Year"],id:\.self) { Text($0) } }.pickerStyle(.segmented)
 if scope == "Month" { Picker("Month", selection: Binding(get: { statsMonth ?? max(0,min(363,today))/28 }, set: { statsMonth = $0 })) { ForEach(0..<13) { Text("Month \($0+1)").tag($0) } } }
 ForEach(year?.goals ?? []) { g in
 let m = metrics(g, in: range())
 if m.target > 0 && range().contains(where: { active(g, $0) }) { statsRow(g, actual: m.actual, expected: m.expected, target: m.target) }
 }
 perfectSummary
 }.navigationTitle("Statistics").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .principal) { brandHeader } }
 }
 func statsRow(_ g: Goal, actual: Double, expected: Double, target: Double) -> some View {
 let pace = expected > 0 ? actual/expected : 0
 let status = expected == 0 ? "Not started" : "Of target attained"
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
 var settings: some View { Form { Section("Appearance") { Picker("Theme", selection:$theme) { ForEach(["System","Light","Dark"],id:\.self) { Text($0).tag($0) } } }; Section("Account") { Text("Local prototype — no sign-in or cloud sync yet.") }; Section("Your year") { if let y = year { Text(y.start,style:.date) }; Text("364 tracking days. Remaining days before the next anniversary are reflection days.") }; Section { Button("About 364") { showAbout = true } } }.navigationTitle("Profile") }
}
struct GoalEditor: View {
 @Environment(\.dismiss) var dismiss
 @State var draft: Goal
 @FocusState private var editorField: Int?
 let onSave: (Goal)->Void
 init(goal: Goal?, day: Int, onSave: @escaping (Goal)->Void) { _draft = State(initialValue: goal ?? Goal(name:"",numeric:false,target:1,period:"day",created:day)); self.onSave = onSave }
 var body: some View { NavigationStack { Form { TextField("Goal name",text:$draft.name).focused($editorField, equals: 0).submitLabel(.done).onSubmit { editorField = nil }; Picker("Target period",selection:$draft.period) { ForEach(["day","week","month","year"],id:\.self) { Text($0.capitalized).tag($0) } }; TextField("Target amount",value:$draft.target,format:.number).keyboardType(.decimalPad).focused($editorField, equals: 1); Text("You can record progress on any active goal each day, regardless of its target period. Missing a day does not prevent later check-ins.").font(.caption).foregroundStyle(.secondary); Text("Changing a target recalculates historical statistics in this prototype.").font(.caption) }.scrollDismissesKeyboard(.interactively).safeAreaInset(edge: .bottom) { if editorField != nil { Button("Hide keyboard") { editorField = nil }.buttonStyle(.borderedProminent).frame(maxWidth: .infinity).padding(8).background(.regularMaterial) } }.navigationTitle("Goal").toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { editorField = nil } }; ToolbarItem(placement:.cancellationAction) { Button("Cancel") { dismiss() } }; ToolbarItem(placement:.confirmationAction) { Button("Save") { draft.name = draft.name.trimmingCharacters(in:.whitespacesAndNewlines); onSave(draft); dismiss() }.disabled(draft.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || !draft.target.isFinite || draft.target <= 0 || (draft.target.rounded() != draft.target || draft.target > (draft.period == "day" ? 1 : draft.period == "week" ? 7 : draft.period == "month" ? 28 : 364))) } } } }
}

struct Welcome364: View {
 let firstVisit: Bool
 let onContinue: () -> Void
 var body: some View {
 ScrollView {
 VStack(spacing: 24) {
 VStack(spacing: 2) {
 Text("364").font(.system(size: 84, weight: .black)).foregroundStyle(Color.green)
 Text("Build You").font(.title.bold())
 }
 Text("A calendar that just makes sense.").font(.title3.bold()).multilineTextAlignment(.center)
 HStack(alignment: .top, spacing: 12) {
 metric("28", "Days per month")
 metric("4", "Weeks per month")
 metric("13", "Months per year")
 }
 Divider().overlay(Color.white.opacity(0.2))
 VStack(alignment: .leading, spacing: 16) {
 Text("At 364, every month has 28 days, starts on a Sunday and ends on a Saturday. Four weeks per month. Thirteen months per year. It just makes sense.")
 Text("Set your goals and mark your accomplishments daily on a calendar designed to fit the way your life runs.")
 Text("Making it easier to track your progress, stay accountable and achieve your personal goals.")
 }.font(.body).frame(maxWidth: .infinity, alignment: .leading)
 VStack(spacing: 6) {
 Text("Every Day. Your Way.").font(.title3.bold())
 Text("Build You.").font(.largeTitle.bold()).foregroundStyle(Color.green)
 }.multilineTextAlignment(.center)
 Button(action: onContinue) {
 Text(firstVisit ? "Let's Get Started" : "Back to Building You").font(.headline).foregroundStyle(Color.black).frame(maxWidth: .infinity).padding(16).background(Color.green, in: RoundedRectangle(cornerRadius: 14))
 }.buttonStyle(.plain)
 }.padding(24).frame(maxWidth: 540).frame(maxWidth: .infinity)
 }.foregroundStyle(Color.white).background(Color.black.ignoresSafeArea()).preferredColorScheme(.dark)
 }
 func metric(_ number: String, _ label: String) -> some View {
 VStack(spacing: 6) { Text(number).font(.largeTitle.bold()).foregroundStyle(Color.green); Text(label).font(.caption).multilineTextAlignment(.center) }.frame(maxWidth: .infinity)
 }
}
