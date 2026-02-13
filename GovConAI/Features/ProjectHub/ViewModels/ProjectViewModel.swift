import Foundation
import SwiftUI
import Observation
import GRDB

@Observable
@MainActor
final class ProjectViewModel {
    var projects: [Project] = []
    var selectedProject: Project?
    var tasks: [ProjectTask] = []
    var milestones: [Milestone] = []
    var isLoading = false
    var errorMessage: String?
    var searchText = ""
    var statusFilter: Project.ProjectStatus?
    
    var filteredProjects: [Project] {
        var result = projects
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                ($0.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        if let filter = statusFilter {
            result = result.filter { $0.status == filter }
        }
        return result
    }
    
    var activeProjects: Int { projects.filter { $0.status == .active }.count }
    
    var taskCompletion: Double {
        guard !tasks.isEmpty else { return 0 }
        return Double(tasks.filter { $0.status == .done }.count) / Double(tasks.count)
    }
    
    nonisolated(unsafe) private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func fetchProjects() async {
        isLoading = true
        defer { isLoading = false }
        do {
            projects = try await dbQueue.read { db in
                try Project.order(Column("name")).fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func saveProject(_ project: Project) async {
        do {
            try await dbQueue.write { [project] db in
                var mutable = project
                try mutable.save(db)
            }
            await fetchProjects()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteProject(_ project: Project) async {
        do {
            _ = try await dbQueue.write { db in
                try Project.deleteOne(db, key: project.id)
            }
            if selectedProject?.id == project.id {
                selectedProject = nil
                tasks = []
                milestones = []
            }
            await fetchProjects()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func selectProject(_ project: Project) async {
        selectedProject = project
        await fetchProjectDetails(projectId: project.id)
    }
    
    func fetchProjectDetails(projectId: UUID) async {
        do {
            tasks = try await dbQueue.read { db in
                try ProjectTask
                    .filter(Column("projectId") == projectId)
                    .order(Column("priority").asc, Column("status").asc)
                    .fetchAll(db)
            }
            milestones = try await dbQueue.read { db in
                try Milestone
                    .filter(Column("projectId") == projectId)
                    .order(Column("dueDate").asc)
                    .fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func saveTask(_ task: ProjectTask) async {
        do {
            try await dbQueue.write { [task] db in
                var mutable = task
                try mutable.save(db)
            }
            if let pid = selectedProject?.id {
                await fetchProjectDetails(projectId: pid)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteTask(_ task: ProjectTask) async {
        do {
            _ = try await dbQueue.write { db in
                try ProjectTask.deleteOne(db, key: task.id)
            }
            if let pid = selectedProject?.id {
                await fetchProjectDetails(projectId: pid)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func saveMilestone(_ milestone: Milestone) async {
        do {
            try await dbQueue.write { [milestone] db in
                var mutable = milestone
                try mutable.save(db)
            }
            if let pid = selectedProject?.id {
                await fetchProjectDetails(projectId: pid)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func toggleTaskStatus(_ task: ProjectTask) async {
        var updated = task
        updated.status = task.status == .done ? .todo : .done
        await saveTask(updated)
    }
}
