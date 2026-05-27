//
//  ImmersiveView.swift
//  Pull the Pin_Bara
//
//  Created by 이시원 on 5/27/26.
//

import SwiftUI
import SwiftUI
import RealityKit
import RealityKitContent

struct ImmersiveView: View {
    
    // 안전핀 분리 상태 (false = 꽂혀있음, true = 분리됨)
    @State private var isPinRemoved = false
    
    // 소화기 본체 Entity 저장
    @State private var bodyEntity: Entity? = nil
    
    // 안전핀 Entity 저장
    @State private var pinEntity: Entity? = nil

    var body: some View {
        RealityView { content in
            
            // 소화기 본체 불러오기
            guard let body = try? await Entity(named: "Body",
                                              in: realityKitContentBundle) else { return }
            
            // 눈앞 위치에 배치 [좌우, 높이, 앞뒤]
            body.position = [0, 1, -1]
            
            // 본체 터치 인식
            body.components.set(InputTargetComponent())
            
            // 본체 충돌 영역 (투명 박스)
            body.components.set(CollisionComponent(
                shapes: [.generateBox(size: [0.1, 0.2, 0.1])]
            ))
            
            // 안전핀 찾기 (본체 자식으로 들어있음)
            if let pin = body.findEntity(named: "InsideCaliper") {
                
                // 안전핀 터치 인식
                pin.components.set(InputTargetComponent())
                
                // 안전핀 충돌 영역
                pin.components.set(CollisionComponent(
                    shapes: [.generateBox(size: [0.05, 0.05, 0.05])]
                ))
                
                // 나중에 쓰려고 저장
                pinEntity = pin
            }
            
            // 씬에 추가
            content.add(body)
            print("Body 로드됨")
            print("안전핀 찾음: \(body.findEntity(named: "InsideCaliper") != nil)")
            
            // 나중에 쓰려고 저장
            bodyEntity = body
        }
        
        // 드래그 제스처
        .gesture(
            DragGesture()
                .targetedToAnyEntity()
                .onChanged { value in
                    let entity = value.entity
                    let newPosition = value.convert(
                        value.location3D,
                        from: .local,
                        to: entity.parent ?? entity
                    )
                    
                    // 안전핀을 드래그할 때
                    if entity.name == "InsideCaliper" {
                        
                        // 아직 분리 안 됐으면
                        if !isPinRemoved {
                            
                            // 일정 거리 이상 당기면 분리
                            let distance = sqrt(
                                pow(value.translation.width, 2) +
                                pow(value.translation.height, 2)
                            )
                            
                            if distance > 0.05 {
                                separatePin()
                            }
                            
                        } else {
                            // 분리된 후에는 안전핀만 독립적으로 움직임
                            entity.position = newPosition
                        }
                    }
                    
                    // 본체를 드래그할 때 (안전핀 분리 전후 모두 본체만 움직임)
                    if entity.name == "Body" {
                        entity.position = newPosition
                    }
                }
        )
    }
    
    // 안전핀 분리 함수
    func separatePin() {
        guard !isPinRemoved,
              let pin = pinEntity,
              let body = bodyEntity else { return }
        
        isPinRemoved = true
        
        // 안전핀의 현재 월드 위치 저장
        let worldPosition = pin.position(relativeTo: nil)
        
        // 본체(부모)에서 안전핀 분리
        pin.removeFromParent()
        
        // 씬 최상위에 독립 오브젝트로 추가
        body.parent?.addChild(pin)
        
        // 원래 위치에 배치
        pin.setPosition(worldPosition, relativeTo: nil)
        
        print("✅ 안전핀 분리 완료!")
    }
}

#Preview(immersionStyle: .mixed) {
    ImmersiveView()
        .environment(AppModel())
}
