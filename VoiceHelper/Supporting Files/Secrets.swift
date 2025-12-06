//
//  Secrets.swift
//  VoiceHelper
//
//  Created by Марія on 06.12.2025.
//

import Foundation

enum Secrets {
    static var groqApiKey: String {
        guard
            let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
            let data = try? Data(contentsOf: url),
            let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let key = plist["GROQ_API_KEY"] as? String
        else {
            return ""
        }
        return key
    }
}
