//
//  AepisodeTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/20/26.
//

@testable import aepisode
import Foundation
import Testing

struct AepisodeTests {
    @Test func 테스트가_앱_안에서_실행된다() {
        #expect(Bundle.main.bundleIdentifier == "com.aepisode.app")
    }
}
