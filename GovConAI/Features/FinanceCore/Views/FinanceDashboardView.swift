import SwiftUI
import Charts

struct FinanceDashboardView: View {
    @State private var viewModel = FinanceViewModel()
    @State private var showAddInvoice = false
    @State private var showAddExpense = false
    @State private var editingInvoice: Invoice?
    @State private var editingExpense: Expense?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header & Controls
                HStack {
                    Picker("Period", selection: $viewModel.selectedPeriod) {
                        ForEach(FinanceViewModel.TimePeriod.allCases) { period in
                            Text(period.rawValue).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 300)
                    
                    Spacer()
                    
                    Menu {
                        Button(action: { showAddInvoice = true }) {
                            Label("New Invoice", systemImage: "doc.text")
                        }
                        Button(action: { showAddExpense = true }) {
                            Label("Log Expense", systemImage: "creditcard")
                        }
                    } label: {
                        Label("Add New", systemImage: "plus")
                    }
                    .menuStyle(.borderedButton)
                }
                .padding(.horizontal)

                // KPI Cards
                HStack(spacing: 16) {
                    FinancialCard(
                        title: "Revenue",
                        value: viewModel.totalRevenue,
                        icon: "arrow.up.circle.fill",
                        color: .green
                    )
                    FinancialCard(
                        title: "Expenses",
                        value: viewModel.totalExpenses,
                        icon: "arrow.down.circle.fill",
                        color: .red
                    )
                    FinancialCard(
                        title: "Net Income",
                        value: viewModel.netIncome,
                        icon: "scale.3d",
                        color: .blue
                    )
                    FinancialCard(
                        title: "Pending",
                        value: viewModel.pendingRevenue,
                        icon: "clock.fill",
                        color: .orange
                    )
                }
                .padding(.horizontal)

                // Charts Section (Placeholder for now)
                HStack(spacing: 16) {
                    VStack(alignment: .leading) {
                        Text("Revenue vs Expenses")
                            .font(.headline)
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.controlBackgroundColor))
                            .frame(height: 200)
                            .overlay {
                                Text("Chart Placeholder")
                                    .foregroundStyle(.secondary)
                            }
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Expense Breakdown")
                            .font(.headline)
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.controlBackgroundColor))
                            .frame(height: 200)
                            .overlay {
                                Text("Chart Placeholder")
                                    .foregroundStyle(.secondary)
                            }
                    }
                }
                .padding(.horizontal)
                
                // Recent Transactions List
                HStack(alignment: .top, spacing: 20) {
                    // Invoices
                    VStack(alignment: .leading) {
                        Text("Recent Invoices").font(.headline)
                        if viewModel.invoices.isEmpty {
                            ContentUnavailableView("No Invoices", systemImage: "doc.text")
                        } else {
                            ForEach(viewModel.invoices.prefix(5)) { invoice in
                                TransactionRow(
                                    title: invoice.invoiceNumber,
                                    subtitle: invoice.status.rawValue.capitalized,
                                    amount: invoice.amount,
                                    isPositive: true,
                                    onEdit: { editingInvoice = invoice },
                                    onDelete: { Task { await viewModel.deleteInvoice(invoice) } }
                                )
                                Divider()
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .top)
                    
                    // Expenses
                    VStack(alignment: .leading) {
                        Text("Recent Expenses").font(.headline)
                        if viewModel.expenses.isEmpty {
                            ContentUnavailableView("No Expenses", systemImage: "creditcard")
                        } else {
                            ForEach(viewModel.expenses.prefix(5)) { expense in
                                TransactionRow(
                                    title: expense.category.rawValue.capitalized,
                                    subtitle: expense.date.formatted(date: .abbreviated, time: .omitted),
                                    amount: expense.amount,
                                    isPositive: false,
                                    onEdit: { editingExpense = expense },
                                    onDelete: { Task { await viewModel.deleteExpense(expense) } }
                                )
                                Divider()
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .top)
                }
                .padding()
            }
            .padding(.vertical)
        }
        .background(Color(.windowBackgroundColor))
        .navigationTitle("Finance Core")
        .task { await viewModel.fetchData() }
        .sheet(isPresented: $showAddInvoice) {
            AddInvoiceView { invoice in
                Task { await viewModel.saveInvoice(invoice) }
            }
        }
        .sheet(item: $editingInvoice) { invoice in
            AddInvoiceView(onSave: { updated in
                Task { await viewModel.saveInvoice(updated) }
            }, existing: invoice)
        }
        .sheet(isPresented: $showAddExpense) {
            AddExpenseView { expense in
                Task { await viewModel.saveExpense(expense) }
            }
        }
        .sheet(item: $editingExpense) { expense in
            AddExpenseView(onSave: { updated in
                Task { await viewModel.saveExpense(updated) }
            }, existing: expense)
        }
    }
}

struct FinancialCard: View {
    let title: String
    let value: Double
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.title2)
                Spacer()
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
            }
            
            Text(value.formatted(.currency(code: "USD")))
                .font(.title2)
                .bold()
                .contentTransition(.numericText())
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct TransactionRow: View {
    let title: String
    let subtitle: String
    let amount: Double
    let isPositive: Bool
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title)
                    .font(.subheadline)
                    .bold()
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text((isPositive ? "+" : "-") + amount.formatted(.currency(code: "USD")))
                .font(.subheadline)
                .bold()
                .foregroundStyle(isPositive ? .green : .primary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .contextMenu {
            Button("Edit", action: onEdit)
            Button("Delete", role: .destructive, action: onDelete)
        }
    }
}
