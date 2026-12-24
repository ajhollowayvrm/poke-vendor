import SwiftUI

/// The open chapters on the hub, next to the closest goal (Model/Chapters.swift).
struct ChapterRows: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ForEach(store.openChapters) { chapter in
            let done = chapter.steps.indices.filter { store.isStepDone(chapter, $0) }.count
            let next = chapter.steps.indices.first { !store.isStepDone(chapter, $0) }
            ZoomLink(to: .chapters) {
                HStack {
                    Image(systemName: chapter.icon).foregroundStyle(Theme.cyan)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(chapter.title).font(.caption.weight(.semibold)).foregroundStyle(Theme.text)
                        if let next { Text(chapter.steps[next].text).font(.caption2).foregroundStyle(Theme.muted).lineLimit(1) }
                    }
                    Spacer()
                    Text("\(done) of \(chapter.steps.count)").font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

struct ChaptersView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let open = store.openChapters
        List {
            if open.isEmpty {
                Text(store.chaptersStarted ? "Every chapter is complete. The run goes on." : "The chapters start when you sign a lease or reach a first goal.")
                    .foregroundStyle(Theme.muted).listRowBackground(Theme.surface)
            }
            ForEach(open) { row($0, title: "Open") }
            ForEach(Balance.chapters.filter { store.hasChapter($0.id) }) { row($0, title: "Complete") }
            ForEach(Balance.chapters.filter { c in !store.hasChapter(c.id) && !open.contains { $0.id == c.id } }) { row($0, title: "Later") }
        }
        .navyForm()
        .navigationTitle("Chapters")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ chapter: Chapter, title: String) -> some View {
        let complete = store.hasChapter(chapter.id)
        return Section {
            VStack(alignment: .leading, spacing: 8) {
                Label(chapter.title, systemImage: chapter.icon).font(.headline).foregroundStyle(complete ? Theme.green : Theme.text)
                ForEach(chapter.steps.indices, id: \.self) { i in
                    let done = store.isStepDone(chapter, i)
                    HStack(alignment: .firstTextBaseline) {
                        Image(systemName: done ? "checkmark.circle.fill" : "circle").foregroundStyle(done ? Theme.green : Theme.muted)
                        Text(chapter.steps[i].text).font(.subheadline)
                    }
                }
                Text("Reward: \(chapter.reward).").font(.caption).foregroundStyle(complete ? Theme.green : Theme.cyan)
            }
            if chapter.id == .oneYear, let year = store.data.chapters.year { ZoomLink(to: .chapterSummary(.oneYear)) { ChevronRow(icon: "calendar", title: year.title, detail: "Day \(year.day + 1)") } }
            if chapter.id == .collection, let hall = store.data.chapters.hall { ZoomLink(to: .chapterSummary(.collection)) { ChevronRow(icon: "building.columns.fill", title: hall.title, detail: "Day \(hall.day + 1)") } }
        } header: {
            Text(title)
        }
        .listRowBackground(Theme.surface)
    }
}

/// The yearly summary, or the Hall of Fame of the collection.
struct ChapterSummaryView: View {
    @Environment(GameStore.self) private var store
    let id: Chapter.ID

    var body: some View {
        ScrollView {
            if let s = id == .collection ? store.data.chapters.hall : store.data.chapters.year {
                VStack(spacing: 18) {
                    CelebrationRing(icon: id == .collection ? "building.columns.fill" : "calendar", color: Theme.cyan, size: 110, delay: 0.2)
                    Text(s.title).font(.largeTitle.bold())
                    Text(id == .collection ? "Your collection is in the Hall of Fame. People come to see it, and the run goes on." : "One year of cards, on \(GameCalendar.date(s.day).text).")
                        .multilineTextAlignment(.center).foregroundStyle(Theme.muted)
                    DetailBox(title: "Day \(s.day + 1)") {
                        ForEach(s.lines, id: \.self) { line in
                            HStack {
                                Text(line.label).foregroundStyle(Theme.muted)
                                Spacer()
                                Text(line.value).monospacedDigit()
                            }
                            .font(.subheadline)
                        }
                    }
                }
                .padding(24)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(id == .collection ? "Hall of Fame" : "One year")
        .navigationBarTitleDisplayMode(.inline)
    }
}
