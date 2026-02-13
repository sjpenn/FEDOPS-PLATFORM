import SwiftUI

struct TaskConversationView: View {
    let task: ProjectTask
    @State private var comments: [TaskComment] = []
    @State private var newCommentText: String = ""
    @State private var isSending = false
    
    var body: some View {
        VStack {
            if comments.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("No comments yet")
                        .font(.headline)
                    Text("Be the first to start the conversation on this task.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 16) {
                            ForEach(comments) { comment in
                                CommentBubble(comment: comment)
                                    .id(comment.id)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: comments.count) {
                        if let lastId = comments.last?.id {
                            withAnimation {
                                proxy.scrollTo(lastId, anchor: .bottom)
                            }
                        }
                    }
                }
            }
            
            Divider()
            
            HStack(spacing: 12) {
                TextField("Add a comment...", text: $newCommentText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .padding(8)
                    .background(Color(.controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .frame(minHeight: 36)
                
                Button(action: sendComment) {
                    Image(systemName: "paperplane.fill")
                        .foregroundStyle(.white)
                        .padding(8)
                        .background(newCommentText.isEmpty ? Color.gray : Color.blue)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(newCommentText.isEmpty || isSending)
            }
            .padding()
        }
        .onAppear {
            loadComments()
        }
        .navigationTitle("Collaboration: \(task.title)")
    }
    
    private func loadComments() {
        Task {
            do {
                self.comments = try await CollaborationService.shared.fetchComments(for: task.id)
            } catch {
                print("Failed to load comments: \(error)")
            }
        }
    }
    
    private func sendComment() {
        guard let currentUser = SessionManager.shared.currentUser else { return }
        let text = newCommentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        isSending = true
        let comment = TaskComment(
            id: UUID(),
            taskId: task.id,
            authorId: currentUser.id,
            content: text,
            timestamp: Date()
        )
        
        Task {
            do {
                try await CollaborationService.shared.saveComment(comment)
                self.newCommentText = ""
                self.isSending = false
                loadComments()
            } catch {
                print("Failed to send comment: \(error)")
                self.isSending = false
            }
        }
    }
}

struct CommentBubble: View {
    let comment: TaskComment
    @State private var authorName: String = "Loading..."
    
    var isCurrentUser: Bool {
        SessionManager.shared.currentUser?.id == comment.authorId
    }
    
    var body: some View {
        HStack(alignment: .top) {
            if isCurrentUser { Spacer() }
            
            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
                HStack {
                    Text(authorName)
                        .font(.caption.bold())
                    Text(comment.timestamp.formatted(date: .omitted, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                Text(comment.content)
                    .padding(10)
                    .background(isCurrentUser ? Color.blue : Color(.controlBackgroundColor))
                    .foregroundStyle(isCurrentUser ? .white : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            
            if !isCurrentUser { Spacer() }
        }
        .onAppear {
            Task {
                self.authorName = await CollaborationService.shared.getAuthorName(id: comment.authorId)
            }
        }
    }
}

#Preview {
    TaskConversationView(task: ProjectTask(
        id: UUID(),
        projectId: UUID(),
        title: "Review RFP Compliance",
        status: .todo,
        priority: 1,
        isAIRecommended: true
    ))
}
