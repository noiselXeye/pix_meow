# Pixel Cat Desktop Prototype

Windows 바탕화면 하단 근처에 작은 픽셀 고양이를 띄우는 프로토타입입니다.

현재 환경에서는 Tauri보다 빠르게 실행 가능한 `PowerShell + WPF` 방식으로 구성했습니다.

## 실행

PowerShell에서 아래 명령으로 실행합니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Start-PixelCat.ps1
```

처음 실행 시 데모용 PNG 프레임이 자동 생성됩니다.

## 에셋 교체

기본 에셋 구조는 아래와 같습니다.

```text
assets/
  cats/
    pixel-cat-v1/
      idle/
      sleep/
      walk_left/
      walk_right/
      meta.json
```

`meta.json` 형식은 요청하신 구조를 따릅니다. 새 고양이 에셋을 넣고 `scripts/Start-PixelCat.ps1`에서 경로만 바꾸면 됩니다.

## 동작

- 투명한 프레임리스 창
- 항상 위 표시
- idle, walk_left, walk_right, sleep 랜덤 상태 전환
- 걷는 동안 수평 이동
- 화면 작업 영역 안에서만 이동
- sleep 클릭 시 즉시 기상
- idle 또는 걷기 중 클릭 시 idle로 짧게 리셋

## 설정

`src/Config.psm1`에서 아래 값을 간단히 조절할 수 있습니다.

- `Scale`
- `BaseMovementSpeed`
- 랜덤 행동 시간 범위
