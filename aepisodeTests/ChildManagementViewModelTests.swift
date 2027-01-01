//
//  ChildManagementViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/28/26.
//

@testable import aepisode
import Testing

@MainActor
struct ChildManagementViewModelTests {
    @Test func 출생연도는_서버가_받는_2018년부터_2023년까지_최근_순으로_보여_준다() {
        let viewModel = ChildManagementViewModel()

        #expect(viewModel.birthYears == [2023, 2022, 2021, 2020, 2019, 2018])
    }
}
