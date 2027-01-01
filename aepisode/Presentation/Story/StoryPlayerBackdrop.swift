//
//  StoryPlayerBackdrop.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import SwiftUI

struct StoryPlayerBackdrop: View {
    let image: ImageResource

    var body: some View {
        Color.clear
            .overlay {
                Image(image)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
