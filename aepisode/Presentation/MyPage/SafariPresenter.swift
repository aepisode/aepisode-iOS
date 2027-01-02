//
//  SafariPresenter.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

import SafariServices
import SwiftUI

/// Apple이 `SFSafariViewController`를 자식 뷰 컨트롤러로 넣지 못하게 해서, SwiftUI `sheet` 대신 직접 띄운다.
final class SafariPresenter {
    fileprivate weak var anchor: UIViewController?

    func open(_ url: URL) {
        guard let anchor, anchor.presentedViewController == nil else {
            return
        }
        let safari = SFSafariViewController(url: url)
        safari.modalPresentationStyle = .pageSheet
        anchor.present(safari, animated: true)
    }
}

extension View {
    func safariPresenter(_ presenter: SafariPresenter) -> some View {
        return background {
            SafariAnchor(presenter: presenter)
                .accessibilityHidden(true)
        }
    }
}

private struct SafariAnchor: UIViewControllerRepresentable {
    let presenter: SafariPresenter

    func makeUIViewController(context _: Context) -> UIViewController {
        let anchor = UIViewController()
        anchor.view.backgroundColor = .clear
        presenter.anchor = anchor
        return anchor
    }

    func updateUIViewController(_: UIViewController, context _: Context) {}
}
