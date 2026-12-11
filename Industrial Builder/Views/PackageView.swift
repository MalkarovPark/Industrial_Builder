//
//  PackageView.swift
//  Industrial Builder
//
//  Created by Artem on 09.10.2023.
//

import SwiftUI
import PhotosUI
import IndustrialKit

struct PackageView: View
{
    @Binding var document: STCDocument
    
    @EnvironmentObject var base_stc: StandardTemplateConstruct
    
    var body: some View
    {
        VStack(spacing: 0)
        {
            InfoView(document: $document)
        }
        //.presentationSizing(.fitted)
        /*.toolbar
        {
            Button(action: { build_view_presented = true })
            {
                Image(systemName: "square.and.arrow.up.on.square")
            }
            #if os(visionOS)
            .buttonBorderShape(.circle)
            #endif
        }*/
        #if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
        #if os(iOS)
        .toolbarBackground(.visible, for: .navigationBar)
        #endif
        #endif
    }
}

struct InfoView: View
{
    @Binding var document: STCDocument
    
    @EnvironmentObject var stc: StandardTemplateConstruct
    @EnvironmentObject var document_handler: DocumentUpdateHandler
    
    #if os(macOS)
    private let columns: [GridItem] = [.init(.adaptive(minimum: 240, maximum: .infinity), spacing: 24)]
    #else
    private let columns: [GridItem] = [.init(.adaptive(minimum: 320, maximum: .infinity), spacing: 24)]
    #endif
    
    var body: some View
    {
        ScrollView(.vertical)
        {
            LazyVGrid(columns: columns, spacing: 24)
            {
                DescriptionTile(stc: stc, on_update: { document_handler.update_info() })
                    .frame(height: 224)
                
                ModulesTile(stc: stc, on_update: { document_handler.update_info() })
                    .frame(height: 224)
                
                ExportTile(stc: stc)
                    .frame(height: 224)
                
                AppDevTile(stc: stc)
                    .frame(height: 224)
            }
            .padding(20)
        }
    }
}

struct IconView<Content: View>: View
{
    let content: () -> Content
    
    var body: some View
    {
        ZStack
        {
            content()
                .scaledToFit()
        }
        .frame(width: 72, height: 72)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview
{
    PackageView(document: .constant(STCDocument()))
        .frame(minWidth: 640, idealWidth: 800, minHeight: 480, idealHeight: 600)
        .environmentObject(StandardTemplateConstruct())
}
