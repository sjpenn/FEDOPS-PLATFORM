import SwiftUI

struct EmployeeDetailView: View {
    let employee: Employee
    let timeEntries: [TimeEntry]
    let onAddTimeEntry: () -> Void
    let onDeleteTimeEntry: (TimeEntry) -> Void
    
    var totalHours: Double {
        timeEntries.reduce(0) { $0 + $1.hours }
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(statusColor.gradient)
                            .frame(width: 56, height: 56)
                        Text(employee.name.prefix(2).uppercased())
                            .font(.title3)
                            .bold()
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(employee.name)
                            .font(.title2)
                            .bold()
                        Text(employee.role)
                            .foregroundStyle(.secondary)
                        Text(employee.email)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(employee.status.rawValue.capitalized)
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(statusColor.opacity(0.15))
                        .foregroundStyle(statusColor)
                        .clipShape(Capsule())
                }
                
                Divider()
                
                // Details Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    DetailCard(label: "Labor Category", value: employee.laborCategory ?? "—")
                    DetailCard(label: "Direct Rate", value: employee.directRate.map { "$\(String(format: "%.2f", $0))/hr" } ?? "—")
                    DetailCard(label: "Clearance", value: employee.clearanceLevel ?? "None")
                    DetailCard(label: "Hire Date", value: employee.hireDate?.formatted(date: .abbreviated, time: .omitted) ?? "—")
                    DetailCard(label: "Total Hours", value: String(format: "%.1f", totalHours))
                    DetailCard(label: "Entries", value: "\(timeEntries.count)")
                }
                
                Divider()
                
                // Time Entries
                HStack {
                    Text("Time Entries")
                        .font(.headline)
                    Spacer()
                    Button(action: onAddTimeEntry) {
                        Label("Log Time", systemImage: "clock.badge.plus")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                
                if timeEntries.isEmpty {
                    Text("No time entries recorded.")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 24)
                } else {
                    ForEach(timeEntries) { entry in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.subheadline)
                                    .bold()
                                if let desc = entry.description {
                                    Text(desc)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            Spacer()
                            Text("\(String(format: "%.1f", entry.hours))h")
                                .font(.headline)
                                .foregroundStyle(.blue)
                            
                            if entry.isApproved {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                    .font(.caption)
                            }
                            
                            Button(role: .destructive) {
                                onDeleteTimeEntry(entry)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 4)
                        Divider()
                    }
                }
            }
            .padding(24)
        }
        .background(Color(.windowBackgroundColor))
    }
    
    private var statusColor: Color {
        switch employee.status {
        case .active: return .green
        case .onLeave: return .orange
        case .terminated: return .red
        case .contractor: return .blue
        }
    }
}

struct DetailCard: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline)
                .bold()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
