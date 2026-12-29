//
//  ConversationGuideListView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct ConversationGuideListView: View {
    var body: some View {
        Text("함께 나눌 이야기 화면이 들어갈 자리입니다")
            .navigationTitle("함께 나눌 이야기")
    }
}

#Preview {
    NavigationStack {
        ConversationGuideListView()
    }
}
