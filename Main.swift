import SwiftUI
import PencilKit
import UIKit

struct Mark: Codable, Identifiable { var id = UUID(); var x: Double; var y: Double; var symbol: String }
struct Sheet: Codable, Identifiable { var id = UUID(); var ink = Data(); var marks: [Mark] = [] }
struct Notebook: Codable, Identifiable { var id = UUID(); var name: String; var pages = [Sheet()] }
final class Library: ObservableObject {
    @Published var books: [Notebook] = [] { didSet { save() } }
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("notebooks.json")
    init() { if let data = try? Data(contentsOf: url), let decoded = try? JSONDecoder().decode([Notebook].self, from: data) { books = decoded } }
    func save() { do { try JSONEncoder().encode(books).write(to: url, options: .atomic) } catch { print(error) } }
}
@main struct RicoApp: App {
    @StateObject var library = Library()
    var body: some Scene { WindowGroup { Home().environmentObject(library) } }
}
struct Home: View {
    @EnvironmentObject var library: Library
    @State private var name = ""
    @State private var adding = false
    var body: some View {
        NavigationStack {
            List {
                ForEach($library.books) { $book in
                    NavigationLink { BookView(book: $book) } label: { Label(book.name, systemImage: "book.closed") }
                }.onDelete { library.books.remove(atOffsets: $0) }
            }.navigationTitle("Music Notebook by Rico")
            .toolbar { Button { adding = true } label: { Label("Sổ mới", systemImage: "plus") } }
            .alert("Tên sổ mới", isPresented: $adding) { TextField("Tên sổ", text: $name); Button("Tạo") { library.books.append(Notebook(name: name.isEmpty ? "Sổ nhạc" : name)); name = "" }; Button("Hủy", role: .cancel) {} }
        }
    }
}
struct BookView: View {
    @Binding var book: Notebook
    var body: some View {
        List {
            ForEach($book.pages) { $page in
                NavigationLink { Editor(page: $page) } label: { Label("Trang \((book.pages.firstIndex(where: {$0.id == page.id}) ?? 0) + 1)", systemImage: "music.note.list") }
            }.onDelete { book.pages.remove(atOffsets: $0) }.onMove { book.pages.move(fromOffsets: $0, toOffset: $1) }
        }.navigationTitle(book.name).toolbar { EditButton(); Button { book.pages.append(Sheet()) } label: { Label("Thêm trang", systemImage: "plus") } }
    }
}
struct Staff: View {
    var body: some View { Canvas { ctx, size in
        for s in 0..<10 { for l in 0..<5 {
            let y = CGFloat(45+s*100+l*10)
            var p = Path(); p.move(to: CGPoint(x: 35,y: y)); p.addLine(to: CGPoint(x: size.width-35,y: y)); ctx.stroke(p, with: .color(.black.opacity(0.65)), lineWidth: 0.7)
        }}
    } }
}
struct Editor: View {
    @Binding var page: Sheet
    @State private var mode = "Bút"
    @State private var symbol = "♩"
    @State private var command = 0
    @State private var undo = false
    @State private var pdf: URL?
    @State private var sharing = false
    var paper: some View {
        ZStack(alignment: .topLeading) {
            Color.white
            Staff()
            ForEach(page.marks) { mark in Text(mark.symbol).font(.system(size: 32)).foregroundStyle(.black).position(x: mark.x, y: mark.y) }
        }.frame(width: 720, height: 1050)
    }
    var body: some View {
        VStack(spacing: 8) {
            Picker("Công cụ", selection: $mode) { Text("Bút").tag("Bút"); Text("Tẩy").tag("Tẩy"); Text("Nốt").tag("Nốt") }.pickerStyle(.segmented)
            if mode == "Nốt" { ScrollView(.horizontal) { HStack { ForEach(["𝅝","𝅗𝅥","♩","♪","♫","𝄽","♯","♭","♮","𝄞","𝄢"], id: \.self) { s in Button(s) { symbol = s }.font(.title2).padding(6).background(symbol == s ? Color.blue.opacity(0.2) : Color.clear) }; Button("Xóa nốt cuối") { if !page.marks.isEmpty { page.marks.removeLast() } } } } }
            ScrollView([.horizontal,.vertical]) {
                ZStack(alignment: .topLeading) {
                    paper
                    InkView(data: $page.ink, erasing: mode == "Tẩy", command: command, undo: undo).frame(width: 720,height: 1050).allowsHitTesting(mode != "Nốt")
                    if mode == "Nốt" { Color.clear.contentShape(Rectangle()).gesture(SpatialTapGesture().onEnded { v in page.marks.append(Mark(x: v.location.x, y: v.location.y, symbol: symbol)) }) }
                }.frame(width: 720,height: 1050)
            }
        }.padding(8).navigationTitle("Trang nhạc").toolbar {
            Button { undo = true; command += 1 } label: { Image(systemName: "arrow.uturn.backward") }
            Button { undo = false; command += 1 } label: { Image(systemName: "arrow.uturn.forward") }
            Button { exportPDF() } label: { Image(systemName: "square.and.arrow.up") }
        }.sheet(isPresented: $sharing) { if let pdf { ShareView(url: pdf) } }
    }
    @MainActor func exportPDF() {
        let renderer = ImageRenderer(content: paper)
        guard let image = renderer.uiImage else { return }
        let rect = CGRect(x: 0,y: 0,width: 720,height: 1050)
        let ink = (try? PKDrawing(data: page.ink))?.image(from: rect, scale: 2)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Trang-nhac-\(page.id).pdf")
        do { try UIGraphicsPDFRenderer(bounds: rect).writePDF(to: url) { ctx in ctx.beginPage(); image.draw(in: rect); ink?.draw(in: rect) }; pdf = url; sharing = true } catch { print(error) }
    }
}
struct ShareView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
struct InkView: UIViewRepresentable {
    @Binding var data: Data
    var erasing: Bool
    var command: Int
    var undo: Bool
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> PKCanvasView {
        let v = PKCanvasView(); v.backgroundColor = .clear; v.isOpaque = false; v.drawingPolicy = .anyInput; v.isScrollEnabled = false
        if let drawing = try? PKDrawing(data: data) { v.drawing = drawing }
        v.delegate = context.coordinator; return v
    }
    func updateUIView(_ v: PKCanvasView, context: Context) {
        context.coordinator.parent = self
        if erasing { v.tool = PKEraserTool(.vector) } else { v.tool = PKInkingTool(.pen, color: .black, width: 2) }
        if context.coordinator.last != command { context.coordinator.last = command; DispatchQueue.main.async { if undo { v.undoManager?.undo() } else { v.undoManager?.redo() } } }
    }
    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: InkView; var last = 0
        init(_ parent: InkView) { self.parent = parent }
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) { let d = canvasView.drawing.dataRepresentation(); if parent.data != d { parent.data = d } }
    }
}
