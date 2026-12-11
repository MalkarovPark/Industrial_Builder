//
//  SceneListView.swift
//  Industrial Builder
//
//  Created by Artem on 04.11.2023.
//

import SwiftUI
import UniformTypeIdentifiers
import RealityKit

import IndustrialKit
import IndustrialKitUI

// MARK: - EntityListView
struct EntityListView: View
{
    @Binding var document: STCDocument
    
    @EnvironmentObject var base_stc: StandardTemplateConstruct
    @EnvironmentObject var document_handler: DocumentUpdateHandler
    
    @State private var is_targeted = false
    @State private var load_panel_presented = false
    
    private let columns: [GridItem] = [.init(.adaptive(minimum: 160, maximum: .infinity), spacing: 24)]
    
    @State private var search_text: String = String()
    
    #if os(macOS) || os(iOS)
    @State private var is_pan = false
    #endif
    
    #if os(visionOS)
    @State private var is_entity_view_presented = false
    #endif
    
    var body: some View
    {
        VStack(spacing: 0)
        {
            if !base_stc.entity_items.isEmpty
            {
                ScrollView(.vertical)
                {
                    LazyVGrid(columns: columns, spacing: 24)
                    {
                        ForEach(filtered_items)
                        { item in
                            EntityCard(entity_item: item)
                            { is_presented in
                                #if os(macOS) || os(iOS)
                                EntityFileView(entity: item.entity, is_pan: $is_pan)
                                    .frame(minWidth: 320, idealWidth: 640, maxWidth: 800,
                                           minHeight: 240, idealHeight: 480, maxHeight: 600)
                                    .modifier(SheetCaption(is_presented: is_presented, label: item.name, plain: false))
                                    .overlay(alignment: .topTrailing)
                                    {
                                        Button(action: { is_pan.toggle() })
                                        {
                                            Image(systemName: is_pan ? "move.3d" : "rotate.3d")
                                                .contentTransition(.symbolEffect(.replace.offUp.byLayer))
                                                .animation(.easeInOut(duration: 0.3), value: is_pan)
                                                .modifier(CircleButtonImageFramer())
                                        }
                                        .keyboardShortcut(.cancelAction)
                                        #if !os(visionOS)
                                        .modifier(CircleButtonGlassBorderer())
                                        #else
                                        .buttonBorderShape(.circle)
                                        .controlSize(.large)
                                        .buttonStyle(.bordered)
                                        #endif
                                        .keyboardShortcut(.cancelAction)
                                        #if os(macOS) || os(iOS)
                                        .padding(10)
                                        #else
                                        .padding(16)
                                        #endif
                                    }
                                #else
                                EntityFileView(entity: item.entity)
                                    .frame(minWidth: 320, idealWidth: 640, maxWidth: 800,
                                           minHeight: 240, idealHeight: 480, maxHeight: 600)
                                    .modifier(SheetCaption(is_presented: is_presented, label: item.name, plain: true))
                                    .onAppear { is_entity_view_presented = true }
                                    .onDisappear { is_entity_view_presented = false }
                                #endif
                            }
                        }
                    }
                    .padding(20)
                }
                .animation(.spring(), value: filtered_items)
                #if os(visionOS)
                .opacity(load_panel_presented || is_entity_view_presented ? 0 : 1)
                #endif
            }
            else
            {
                ContentUnavailableView
                {
                    Label("No Entities", systemImage: "cube")
                }
            }
        }
        .overlay
        {
            if is_targeted
            {
                VStack
                {
                    Text("Drop entities here").foregroundColor(.secondary).padding()
                }
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.opacity.animation(.easeInOut(duration: 0.2)))
            }
        }
        /*.overlay
        {
            AssetsLoadingPane(assets_loading: !base_stc.entities_loaded)
        }*/
        .onDrop(of: [UTType.fileURL], isTargeted: $is_targeted)
        { providers in
            
            Task
            {
                let urls = await extract_urls(from: providers)
                await base_stc.load_entities(from: urls, to: document)
                {
                    document_handler.update_entities()
                }
            }
            
            return true
        }
        .toolbar
        {
            Button(action: { load_panel_presented = true })
            {
                Image(systemName: "square.and.arrow.down")
            }
            #if os(visionOS)
            .buttonBorderShape(.circle)
            #endif
            .fileImporter(isPresented: $load_panel_presented, allowedContentTypes: [.usdz, .realityFile], allowsMultipleSelection: true)
            { result in
                switch result
                {
                case .success(let urls):
                    Task
                    {
                        await base_stc.load_entities(from: urls, to: document)
                        {
                            document_handler.update_entities()
                        }
                    }
                case .failure(let error):
                    break //print("Import error:", error.localizedDescription)
                }
            }
        }
        .searchable(text: $search_text)
    }
    
    private func extract_urls(from providers: [NSItemProvider]) async -> [URL]
    {
        var result = [URL]()
        
        for provider in providers
        {
            guard provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
            else { continue }
            
            do
            {
                let data = try await load_file_url_data(from: provider)
                
                if let url = URL(dataRepresentation: data, relativeTo: nil)
                {
                    result.append(url)
                }
            }
            catch
            {
                //print(error.localizedDescription)
            }
        }
        
        return result
        
        func load_file_url_data(from provider: NSItemProvider) async throws -> Data
        {
            try await withCheckedThrowingContinuation
            { continuation in
                provider.loadDataRepresentation(
                    forTypeIdentifier: UTType.fileURL.identifier
                )
                { data, error in
                    
                    if let error = error
                    {
                        continuation.resume(throwing: error)
                        return
                    }
                    
                    guard let data = data
                    else
                    {
                        continuation.resume(
                            throwing: NSError(
                                domain: "DropError",
                                code: -1
                            )
                        )
                        return
                    }
                    
                    continuation.resume(returning: data)
                }
            }
        }
    }
    
    private func handle_file_sequential(url: URL) async
    {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        
        do
        {
            let entity = try await Entity(contentsOf: url)
            let item = EntityItem(
                name: url.lastPathComponent,
                entity: entity,
                source_url: url
            )
            
            await MainActor.run
            {
                base_stc.entity_items.append(item)
                document_handler.update_entities()
            }
        }
        catch
        {
            //print(error.localizedDescription)
        }
    }
    
    private var filtered_items: [EntityItem]
    {
        if search_text.isEmpty
        {
            return base_stc.entity_items
        }
        
        return base_stc.entity_items.filter
        {
            $0.name.localizedCaseInsensitiveContains(search_text)
        }
    }
}

/*private struct AssetsLoadingPane: View
{
    let assets_loading: Bool
    
    var body: some View
    {
        ZStack
        {
            if assets_loading
            {
                ProgressView(
                    label:
                        {
                            Text("Loading Assets...")
                                .font(.caption)
                                .foregroundStyle(Color.secondary)
                        }
                )
                .progressViewStyle(.circular)
                .padding()
                #if os(macOS) || os(iOS)
                .background
                {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(.thinMaterial)
                }
                #else
                .scaleEffect(1.05)
                #endif
                #if os(iOS)
                .scaleEffect(1.25)
                #endif
            }
        }
        .animation(.easeInOut(duration: 0.3), value: assets_loading)
    }
}*/

#Preview
{
    EntityListView(document: .constant(STCDocument()))
        .environmentObject(StandardTemplateConstruct())
        .environmentObject(DocumentUpdateHandler())
}
