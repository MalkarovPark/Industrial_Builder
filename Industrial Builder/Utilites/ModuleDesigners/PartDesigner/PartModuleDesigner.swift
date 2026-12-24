//
//  PartModulesDesigner.swift
//  Industrial Builder
//
//  Created by Artem on 23.04.2024.
//

import SwiftUI
import IndustrialKit

#if os(iOS)
import IndustrialKitUI
#endif

struct PartModuleDesigner: View
{
    @ObservedObject var module: PartModule
    
    @EnvironmentObject var base_stc: StandardTemplateConstruct
    @EnvironmentObject var document_handler: DocumentUpdateHandler
    
    //@State private var inspector_presented = false
    @AppStorage("InspectorPresented") private var inspector_presented: Bool = false
    
    @State private var entity_selector_presented = false
    @State private var is_pan = false
    
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontal_size_class // Horizontal window size handler
    #endif
    
    var body: some View
    {
        ZStack
        {
            if let entity_file_name = module.entity_file_name,
               let entity_file_item = base_stc.entity_items.first(where: { $0.name == entity_file_name })
            {
                #if os(macOS) || os(iOS)
                PartModelView(entity: entity_file_item.entity, is_pan: $is_pan)
                #else
                PartModelView(entity: entity_file_item.entity)
                    .opacity(entity_selector_presented ? 0 : 1)
                    .animation(.easeInOut(duration: 0.2), value: entity_selector_presented)
                #endif
            }
            else
            {
                VStack
                {
                    Text("No Entity")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    
                    Button("Select...")
                    {
                        entity_selector_presented = true
                    }
                    #if !os(macOS)
                    .buttonStyle(.bordered)
                    .padding(4)
                    #endif
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .animation(.spring(), value: module.entity_file_name != nil)
        /*.onAppear
        {
            #if os(macOS) || os(visionOS)
            inspector_presented = true
            #else
            if horizontal_size_class != .compact { inspector_presented = true }
            #endif
        }*/
        .sheet(isPresented: $entity_selector_presented)
        {
            EntitySelectorView(is_presented: $entity_selector_presented)
            { entity_file_name in
                module.entity_file_name = entity_file_name
                document_handler.update_parts()
            }
        }
        .inspector(isPresented: $inspector_presented)
        {
            #if os(macOS) || os(visionOS)
            PartInspectorView(module: module, entity_selector_presented: $entity_selector_presented)
            {
                document_handler.update_parts()
            }
            .inspectorColumnWidth(inspector_width)
            #else
            if horizontal_size_class != .compact
            {
                PartInspectorView(module: module, entity_selector_presented: $entity_selector_presented)
                {
                    document_handler.update_parts()
                }
                .inspectorColumnWidth(inspector_width)
            }
            else
            {
                PartInspectorView(module: module, entity_selector_presented: $entity_selector_presented)
                {
                    document_handler.update_parts()
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .modifier(SheetCaption(is_presented: $entity_selector_presented, label: "Part"/*object_type_name*/))
                .inspectorColumnWidth(inspector_width)
            }
            #endif
        }
        .toolbar
        {
            #if os(macOS) || os(iOS)
            ToolbarSpacer()
            
            ToolbarItem(placement: .primaryAction)
            {
                Button(action: { is_pan.toggle() })
                {
                    Label("View", systemImage: is_pan ? "move.3d" : "rotate.3d")
                        .contentTransition(.symbolEffect(.replace.offUp.byLayer))
                        .animation(.easeInOut(duration: 0.3), value: is_pan)
                }
                .disabled(module.entity_file_name == nil)
            }
            #endif
            
            ToolbarItem(placement: .confirmationAction)
            {
                ControlGroup
                {
                    Button(action: { inspector_presented.toggle() })
                    {
                        #if os(macOS) || os(visionOS)
                        Label("Inspector", systemImage: "sidebar.right")
                        #else
                        Image(systemName: horizontal_size_class != .compact ? "sidebar.right" : "inset.filled.bottomthird.rectangle.portrait")
                        #endif
                    }
                }
            }
        }
    }
}

#Preview
{
    PartModuleDesigner(module: PartModule())
        .environmentObject(StandardTemplateConstruct())
}
