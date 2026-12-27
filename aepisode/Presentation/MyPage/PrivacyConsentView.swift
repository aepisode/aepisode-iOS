//
//  PrivacyConsentView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct PrivacyConsentView: View {
    var body: some View {
        Text("개인정보 동의와 철회 화면이 들어갈 자리입니다")
            .navigationTitle("개인정보 동의와 철회")
    }
}

#Preview {
    NavigationStack {
        PrivacyConsentView()
    }
}
