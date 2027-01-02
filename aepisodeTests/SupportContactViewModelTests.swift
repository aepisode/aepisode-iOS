//
//  SupportContactViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 1/2/27.
//

@testable import aepisode
import Foundation
import Testing

@MainActor
struct SupportContactViewModelTests {
    @Test(arguments: [true, false])
    func 받는_사람을_채워_메일을_열고_열지_못했을_때만_주소를_안내한다(isOpened: Bool) {
        let viewModel = SupportContactViewModel(email: "help@example.org")
        var openedURL: URL?

        viewModel.contact { url, completion in
            openedURL = url
            completion(isOpened)
        }

        #expect(openedURL?.absoluteString == "mailto:help@example.org")
        #expect(viewModel.showsMailUnavailable == !isOpened)
    }
}
