//
//  ptsBundle.swift
//  pts
//
//  Created by dominick bartenope on 4/29/24.
//

import WidgetKit
import SwiftUI

@main
struct ptsBundle: WidgetBundle {
    var body: some Widget {
        pts()
        ptsLiveActivity()
        CountDownActivity()
        RideShareActivityWidget()
        ChargeSessionDebugWidget()
    }
}
