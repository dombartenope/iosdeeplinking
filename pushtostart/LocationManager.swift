//  LocationManager.swift
//  Created by dominick bartenope on 1/9/26.

import Foundation
import CoreLocation
import SwiftUI
import OneSignalFramework

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var userLocation: CLLocationCoordinate2D?
    private let locationManager = CLLocationManager()
    
    override init() {
        super.init()
        self.locationManager.delegate = self
        //Request user to auth access when in use
//        self.locationManager.requestWhenInUseAuthorization()
        OneSignal.Location.requestPermission()
        //Start updating location if possible
        self.locationManager.startUpdatingLocation()
    }
    
    /* Read through array of loc values */
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        userLocation = location.coordinate // Published so will refresh on any view observing this obj
    }
    
    /* Listen for permission granted */
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus){
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            OneSignal.Location.isShared = true
            locationManager.startUpdatingLocation()
        } else {
            OneSignal.Location.isShared = false
        }
    }
    
    
}



