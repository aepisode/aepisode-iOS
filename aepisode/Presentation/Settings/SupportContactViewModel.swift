//
//  SupportContactViewModel.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

import Foundation
import Observation

@Observable
final class SupportContactViewModel {
    let email: String
    var showsMailUnavailable = false

    init(email: String) {
        self.email = email
    }

    func contact(openURL: (URL, @escaping (Bool) -> Void) -> Void) {
        guard let url = URL(string: "mailto:\(email)") else {
            showsMailUnavailable = true
            return
        }
        openURL(url) { [weak self] isOpened in
            if !isOpened {
                self?.showsMailUnavailable = true
            }
        }
    }
}
