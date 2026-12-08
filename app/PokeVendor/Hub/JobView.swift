import SwiftUI

/// The day job: the current job, time off, the job board, and skips (docs/16-time-and-day.md).
struct JobView: View {
    @Environment(GameStore.self) private var store
    @State private var message: String?
    @State private var confirmQuit = false
    @State private var deliveryHours = 2

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let message { Banner(text: message, color: Theme.cyan, icon: "info.circle.fill") }
                current
                timeOff
                board
                delivery
                skips
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Job")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Quit your job?", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Quit", role: .destructive) { store.quitJob() }
            Button("Cancel") {}
        } message: {
            Text("No more paychecks. The sick days and the time off are lost. Rent is still due every 4 weeks.")
        }
    }

    /// The delivery side job (Model/DeliveryJob.swift).
    private var delivery: some View {
        DetailBox(title: "Delivery app ·\u{00A0}side job") {
            Text("Deliver food in a free block of 1 to 4 hours, by car, motorcycle, moped, e-bike, e-scooter, or bike. \(money(Balance.deliveryBasePay)) a drop, \(money(Balance.deliveryPerMile)) a mile, and tips. You pay the gas. Dinner (5 PM to 8 PM) is busiest. The pay is take-home, like your paycheck.")
                .font(.caption).foregroundStyle(Theme.muted)
            if store.hasDeliveryApp {
                Stepper("Shift: \(deliveryHours) hour\(deliveryHours == 1 ? "" : "s")", value: $deliveryHours, in: Balance.deliveryShiftHours)
                    .font(.subheadline)
                let start = store.deliveryStart(hours: deliveryHours)
                let block = store.deliveryBlock(hours: deliveryHours)
                if let line = store.deliveryModeLine() { Text(line).font(.caption).foregroundStyle(Theme.muted) }
                Button(start.map { "Start at \(GameStore.clock($0)) ·\u{00A0}until \(GameStore.clock($0 + Double(deliveryHours)))" } ?? "No free block today") {
                    if let shift = store.workDeliveryShift(hours: deliveryHours) {
                        message = "\(shift.drops) drop\(shift.drops == 1 ? "" : "s"), \(String(format: "%.1f", shift.miles)) miles. You made \(money(shift.pay + shift.tips)) and paid \(money(shift.gas)) in gas: \(money(shift.net)) net.\(shift.badDay ? " A bad rating cut the pay." : "")"
                    } else {
                        message = block ?? "The shift did not start."
                    }
                }
                .primaryButton()
                .disabled(block != nil)
                if let block { Text(block).font(.caption).foregroundStyle(Theme.muted) }
            } else {
                Button("Sign up ·\u{00A0}free") { store.joinDeliveryApp() }.buttonStyle(.borderedTap)
            }
        }
    }

    private var current: some View {
        DetailBox(title: "Your job") {
            if let job = store.job {
                HStack(spacing: 0) {
                    StatCell(label: "Title", value: job.title)
                    StatCell(label: "Weekly pay", value: money(job.weeklyPay), color: Theme.green)
                    StatCell(label: "Sick days", value: "\(store.data.sickDaysLeft)")
                }
                Text("Monday to Friday, 9 AM – 5 PM. Payday is Friday. \(money(job.hourly, decimals: 0)) an hour.")
                    .font(.caption).foregroundStyle(Theme.muted)
                Text("Days worked here: \(store.data.jobState.daysWorked[store.data.jobIndex ?? -1] ?? 0).")
                    .font(.caption).foregroundStyle(Theme.muted)
                Button("Quit", role: .destructive) { confirmQuit = true }
                    .buttonStyle(.borderedTap)
                    .tint(Theme.orange)
            } else {
                Text("No job. Apply on the board below. Rent is still due every 4 weeks.").font(.subheadline).foregroundStyle(Theme.orange)
            }
        }
    }

    private var timeOff: some View {
        DetailBox(title: "Time off ·\u{00A0}\(store.timeOffDays) day\(store.timeOffDays == 1 ? "" : "s") in the bank") {
            if let job = store.job {
                Text("You earn 1 day every \(job.timeOffWeeks) weeks. Book it in advance for a work day. A sick day is for the same morning.")
                    .font(.caption).foregroundStyle(Theme.muted)
                // The 14 days wrap in rows, so no day hides off the edge.
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60), spacing: 8)], spacing: 8) {
                    ForEach(1...14, id: \.self) { offset in
                            let d = store.day + offset
                            let booked = store.data.jobState.timeOffBooked.contains(d)
                            let weekend = d % 7 >= 5
                            Button {
                                if booked { store.cancelTimeOff(d) } else { store.bookTimeOff(d) }
                            } label: {
                                VStack(spacing: 2) {
                                    Text(String(GameStore.weekdays[d % 7].prefix(3))).font(.caption.weight(.semibold))
                                    Text("D\(d + 1)").font(.caption2.monospaced())
                                    Text(weekend ? "off" : booked ? "booked" : "work").font(.caption2)
                                        .foregroundStyle(booked ? Theme.green : weekend ? Theme.muted : Theme.orange)
                                }
                                .frame(maxWidth: .infinity, minHeight: 56)
                                .background(booked ? Theme.green.opacity(0.15) : Theme.background)
                                .overlay(Rectangle().stroke(booked ? Theme.green : Theme.line))
                            }
                            .buttonStyle(.plain)
                            .disabled(weekend || (!booked && !store.canBookTimeOff(d)))
                        }
                }
                if !store.data.jobState.timeOffBooked.isEmpty {
                    Text("Booked: \(store.data.jobState.timeOffBooked.sorted().map { "day \($0 + 1)" }.joined(separator: ", ")). Tap a booked day to cancel it.")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            } else {
                Text("Time off comes with a job.").font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private var board: some View {
        DetailBox(title: "Job board") {
            Text("Applying is free, once a day for each job. Hiring is a dice roll. A better job opens after months of work at the job below it or higher. The office jobs also need a course.")
                .font(.caption).foregroundStyle(Theme.muted)
            ForEach(Array(Job.ladder.enumerated()), id: \.offset) { i, job in
                let open = store.jobOpen(i)
                let mine = store.data.jobIndex == i
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(job.title).font(.subheadline.weight(.semibold)).foregroundStyle(open ? Theme.text : Theme.muted)
                        Text("\(money(job.weeklyPay)) a week ·\u{00A0}\(job.sickDays) sick days ·\u{00A0}\(Int(job.hireChance * 100))% hire chance")
                            .font(.caption).foregroundStyle(Theme.muted)
                        ForEach(store.jobNeeds(i), id: \.self) { need in
                            Text("Needs: \(need)").font(.caption2).foregroundStyle(Theme.orange)
                        }
                        if let course = JobCourse.forJob(i), store.data.life.courses[i] == nil, !open {
                            Button { store.enroll(i) } label: {
                                Text("Enroll ·\u{00A0}\(course.name) ·\u{00A0}\(money(course.cost)) ·\u{00A0}\(course.weeks) weeks")
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                                .font(.caption)
                                .buttonStyle(PillStyle())
                                .disabled(store.courseBlock(i) != nil)
                        }
                    }
                    Spacer()
                    if mine {
                        Tag(text: "YOURS", color: Theme.green)
                    } else {
                        Button(store.data.jobState.appliedDay[i] == store.day ? "Applied" : "Apply") {
                            let hired = store.apply(i)
                            message = hired ? "You got the job: \(job.title)." : "\(job.title): they went with someone else. Try again tomorrow."
                        }
                        .buttonStyle(PillStyle(prominent: true))
                        .disabled(!store.canApply(i))
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var skips: some View {
        DetailBox(title: "Unexcused skips") {
            let count = store.data.jobState.unexcused.count
            Text(count == 0 ? "None in the last 4 weeks." : "\(count) in the last 4 weeks. The next one is \(Int(Balance.firedChances[min(count, Balance.firedChances.count - 1)] * 100))% to get you fired.")
                .font(.subheadline)
            Text("A skip is an unpaid day: \(store.job.map { money($0.weeklyPay / 5) } ?? "$0") off the paycheck. Fired 25%, 50%, then 100%. The count resets after 4 clean weeks.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }
}

func money(_ value: Double, decimals: Int) -> String {
    decimals == 0 ? "$\(Int(value.rounded()))" : money(value)
}
