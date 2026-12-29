//
//  ConversationGuideBeforeViewingView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct ConversationGuideBeforeViewingView: View {
    var body: some View {
        Text("감상 전 안내 화면이 들어갈 자리입니다")
            .navigationTitle("감상 전 안내")
    }
}

#Preview {
    NavigationStack {
        ConversationGuideBeforeViewingView()
    }
}
