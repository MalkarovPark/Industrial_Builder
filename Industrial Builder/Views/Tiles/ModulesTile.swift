//
//  ModulesTile.swift
//  Industrial Builder
//
//  Created by Artem on 11.03.2026.
//

import SwiftUI

struct ModulesTile: View
{
    @ObservedObject var stc: StandardTemplateConstruct
    
    let on_update: () -> ()
    
    enum DeviceMode: String, CaseIterable
    {
        case internal_modules = "internal_modules"
        case external_modules = "external_modules"
        
        var title: String
        {
            switch self
            {
            case .internal_modules: "Internal Modules"
            case .external_modules: "External Modules"
            }
        }
    }
    
    var body: some View
    {
        GlassTile()
        {
            if stc.any_modules_avaliable
            {
                ModuleSelector(stc: stc, on_update: on_update)
                .background(alignment: .bottomTrailing)
                {
                    Text("Modules")
                        //.font(.system(size: 20))
                        .font(.system(size: 20, design: .rounded))
                        .foregroundStyle(.tertiary)
                        .padding(.trailing, 16)
                        .padding(.bottom, 10)
                        //.padding(10)
                }
                /*.overlay(alignment: .bottomLeading)
                {
                    Text("Modules")
                        .font(.system(size: 18, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(10)
                        .background(.bar)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .padding(10)
                }*/
            }
            else
            {
                Text("No Modules")
                    .font(.system(size: 32, design: .rounded))
                    .foregroundStyle(.quinary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

#Preview
{
    ModulesTile(stc: StandardTemplateConstruct(), on_update: {})
        .frame(width: 320, height: 224)
        .padding(32)
}
