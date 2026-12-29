//
//  StoryRowLabel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct StoryRowLabel<TopicAccessory: View>: View {
    let story: Story
    var showsNextIcon = false
    @ViewBuilder let topicAccessory: TopicAccessory

    var body: some View {
        HStack(spacing: 13) {
            Image(.iconPicture)
                .frame(width: 62, height: 62)
                .background(.coverBackground, in: RoundedRectangle(cornerRadius: 12, style: .circular))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(story.title)
                    .scaledTextStyle(size: 15, lineHeight: 22, weight: .bold, relativeTo: .subheadline)
                    .foregroundStyle(.ink)
                HStack(alignment: .top, spacing: 8) {
                    Text(story.topic)
                        .scaledTextStyle(size: 13, lineHeight: 19, relativeTo: .footnote)
                        .foregroundStyle(.inkSecondary)
                        .padding(.top, 3)
                    Spacer(minLength: 0)
                    topicAccessory
                        .layoutPriority(1)
                }
            }
            .padding(.top, 5)
            .frame(minHeight: 62, alignment: .top)

            if showsNextIcon {
                Image(.iconNext)
                    .padding(.bottom, 6)
                    .padding(.trailing, 4)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
    }
}

extension StoryRowLabel where TopicAccessory == EmptyView {
    init(story: Story, showsNextIcon: Bool = false) {
        self.init(story: story, showsNextIcon: showsNextIcon) { EmptyView() }
    }
}
