import SwiftUI
import SwiftData
import PhotosUI
import UIKit
import ShijiCore

/// 记录编辑页（PRD §5.1）。
///
/// 新建与编辑共用：传入 entry 为编辑，nil 为新建。
/// 支持正文、图片（相册/拍照）、标签、重要标记、转成计划。
struct RecordEditorView: View {
    var entry: Entry?

    /// 保存成功后回调，用于告诉调用方「存到哪了」。
    var onSaved: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @Query(sort: \Tag.createdAt) private var allTags: [Tag]

    @State private var text: String
    @State private var imageFileNames: [String]
    @State private var tagIDs: [UUID]
    @State private var isImportant: Bool

    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var isPhotoPickerPresented = false
    @State private var isCameraPresented = false
    @State private var isAddingTag = false
    @State private var newTagName = ""
    @State private var alertMessage: String?
    @State private var previewImage: UIImage?

    @FocusState private var isFocused: Bool

    init(entry: Entry? = nil, onSaved: (() -> Void)? = nil) {
        self.entry = entry
        self.onSaved = onSaved
        _text = State(initialValue: entry?.content ?? "")
        _imageFileNames = State(initialValue: entry?.imageFileNames ?? [])
        _tagIDs = State(initialValue: entry?.tagIDs ?? [])
        _isImportant = State(initialValue: entry?.isImportant ?? false)
    }

    private var trimmedCount: Int {
        text.trimmingCharacters(in: .whitespacesAndNewlines).count
    }

    private var isOverLimit: Bool {
        trimmedCount > ContentLimits.entryContentMax
    }

    private var remainingImageSlots: Int {
        ImageSourcePolicy.remainingSlots(current: imageFileNames.count)
    }

    private var detectedDate: ParsedDate? {
        ChineseDateParser.parseFirst(in: text, reference: .now, calendar: .current)
    }

    var body: some View {
        NavigationStack {
            Form {
                contentSection
                imagesSection
                tagsSection
                optionsSection
            }
            .navigationTitle(entry == nil ? "新建记录" : "编辑记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(trimmedCount == 0 || isOverLimit)
                }
            }
            .onChange(of: selectedPhotos) { _, items in
                Task { await loadPhotos(items) }
            }
            .photosPicker(
                isPresented: $isPhotoPickerPresented,
                selection: $selectedPhotos,
                maxSelectionCount: ImageSourcePolicy.selectionLimit(current: imageFileNames.count),
                matching: .images
            )
            .sheet(isPresented: $isCameraPresented) {
                CameraPicker { image in
                    appendImage(image)
                }
                .ignoresSafeArea()
            }
            .fullScreenCover(item: previewBinding) { payload in
                ImagePreviewView(image: payload.image)
            }
            .alert("提示", isPresented: isAlertPresented) {
                Button("好", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
            .task {
                if entry == nil { isFocused = true }
            }
        }
    }

    // MARK: - 区块

    private var contentSection: some View {
        Section {
            TextEditor(text: $text)
                .frame(minHeight: 150)
                .focused($isFocused)
                .overlay(alignment: .topLeading) {
                    if text.isEmpty {
                        Text("想到什么就写什么…")
                            .foregroundStyle(.tertiary)
                            .padding(.top, 8)
                            .padding(.leading, 5)
                            .allowsHitTesting(false)
                    }
                }

            HStack {
                if let detectedDate {
                    Label("识别到「\(detectedDate.matchedText)」", systemImage: "calendar.badge.clock")
                        .font(.caption)
                        .foregroundStyle(Theme.accent)
                }
                Spacer()
                Text("\(trimmedCount)/\(ContentLimits.entryContentMax)")
                    .font(.caption2)
                    .foregroundStyle(isOverLimit ? Color.red : Color.secondary)
            }
        }
    }

    private var imagesSection: some View {
        Section("图片") {
            if !imageFileNames.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(imageFileNames, id: \.self) { fileName in
                            ThumbnailView(fileName: fileName, size: 72)
                                .onTapGesture {
                                    if let image = ImageStore.load(fileName) {
                                        previewImage = image
                                    }
                                }
                                .overlay(alignment: .topTrailing) {
                                    Button {
                                        removeImage(fileName)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .symbolRenderingMode(.palette)
                                            .foregroundStyle(.white, .black.opacity(0.55))
                                    }
                                    .offset(x: 6, y: -6)
                                }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            if ImageSourcePolicy.canPickFromLibrary(current: imageFileNames.count) {
                // 用菜单代替并排的两个控件：
                // Form 行内的 PhotosPicker 点击命中不稳定，会误触发相邻按钮。
                // 相册改为 .photosPicker(isPresented:) 明确唤起。
                Menu {
                    Button {
                        isPhotoPickerPresented = true
                    } label: {
                        Label("从相册选择", systemImage: "photo.on.rectangle")
                    }

                    if ImageSourcePolicy.canTakePhoto(
                        current: imageFileNames.count,
                        cameraAvailable: CameraPicker.isAvailable
                    ) {
                        Button {
                            isCameraPresented = true
                        } label: {
                            Label("拍照", systemImage: "camera")
                        }
                    }
                } label: {
                    Label("添加图片", systemImage: "plus.circle")
                        .font(.subheadline)
                }
            }

            if !ImageSourcePolicy.canPickFromLibrary(current: imageFileNames.count) {
                Text("已达 \(ImageSourcePolicy.maxImages) 张上限")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var tagsSection: some View {
        Section("标签") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(allTags) { tag in
                        TagChip(
                            name: tag.name,
                            color: Theme.color(fromHex: tag.colorHex),
                            selected: tagIDs.contains(tag.id)
                        )
                        .onTapGesture { toggleTag(tag) }
                    }
                    Button {
                        newTagName = ""
                        isAddingTag = true
                    } label: {
                        Label("新建", systemImage: "plus")
                            .font(.caption)
                    }
                }
                .padding(.vertical, 2)
            }

            if isAddingTag {
                HStack {
                    TextField("标签名，最多 \(ContentLimits.tagNameMax) 个字", text: $newTagName)
                        .textFieldStyle(.roundedBorder)
                    Button("取消") {
                        newTagName = ""
                        isAddingTag = false
                    }
                    .foregroundStyle(.secondary)
                    Button("创建") { createTag() }
                        .disabled(newTagName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .font(.subheadline)
            }
        }
    }

    private var optionsSection: some View {
        Section {
            Toggle(isOn: $isImportant) {
                Label("标记为重要", systemImage: "star")
            }

            if entry != nil {
                Button {
                    convertToPlan()
                } label: {
                    Label("转成计划", systemImage: "clock.badge.checkmark")
                }
            }
        }
    }

    // MARK: - 图片

    private func appendImage(_ image: UIImage) {
        guard let name = ImageStore.save(image) else {
            alertMessage = "图片保存失败"
            return
        }
        imageFileNames.append(name)
    }

    private func removeImage(_ fileName: String) {
        imageFileNames.removeAll { $0 == fileName }
        ImageStore.delete(fileName)
    }

    @MainActor
    private func loadPhotos(_ items: [PhotosPickerItem]) async {
        var added: [String] = []
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let name = ImageStore.save(image) else { continue }
            added.append(name)
        }
        imageFileNames.append(contentsOf: added)
        selectedPhotos = []
    }

    // MARK: - 标签

    private func toggleTag(_ tag: Tag) {
        if let index = tagIDs.firstIndex(of: tag.id) {
            tagIDs.remove(at: index)
        } else {
            tagIDs.append(tag.id)
        }
    }

    private func createTag() {
        do {
            let existing = allTags.map(\.name)
            try Validator.tagCount(allTags.count)
            let name = try Validator.tagName(newTagName, existing: existing)
            let tag = Tag(name: name, colorHex: paletteHex(index: allTags.count))
            context.insert(tag)
            try context.save()
            tagIDs.append(tag.id)
            newTagName = ""
            isAddingTag = false
        } catch {
            alertMessage = (error as? LocalizedError)?.errorDescription ?? "创建失败"
        }
    }

    private func paletteHex(index: Int) -> String {
        let palette = ["F2994A", "27AE60", "2D9CDB", "9B51E0", "EB5757", "F2C94C"]
        return palette[index % palette.count]
    }

    // MARK: - 保存与转换

    private func save() {
        do {
            let content = try Validator.entryContent(text)
            try Validator.imageCount(imageFileNames.count)
            let title = Validator.deriveTitle(from: content)

            if let entry {
                entry.title = title
                entry.content = content
                entry.imageFileNames = imageFileNames
                entry.tagIDs = tagIDs
                entry.isImportant = isImportant
                entry.updatedAt = .now
            } else {
                let newEntry = Entry(
                    title: title,
                    content: content,
                    imageFileNames: imageFileNames,
                    tagIDs: tagIDs,
                    isImportant: isImportant
                )
                context.insert(newEntry)
            }

            try context.save()
            onSaved?()
            dismiss()
        } catch {
            alertMessage = (error as? LocalizedError)?.errorDescription ?? "保存失败"
        }
    }

    private func convertToPlan() {
        guard let entry else { return }
        let plan = PlanFactory.makePlan(from: entry)
        context.insert(plan)
        try? context.save()

        if plan.dueDate != nil {
            alertMessage = "已转成计划，并带上了识别到的期限。"
        } else {
            alertMessage = "已转成计划，没有识别到日期，可以在「期限」里补一个。"
        }
    }

    // MARK: - 绑定

    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { presented in if !presented { alertMessage = nil } }
        )
    }

    private var previewBinding: Binding<PreviewPayload?> {
        Binding(
            get: {
                guard let previewImage else { return nil }
                return PreviewPayload(image: previewImage)
            },
            set: { payload in
                if payload == nil { previewImage = nil }
            }
        )
    }
}

/// 用于 fullScreenCover(item:) 的可识别包装。
struct PreviewPayload: Identifiable {
    let id = UUID()
    let image: UIImage
}

#Preview {
    RecordEditorView()
}
