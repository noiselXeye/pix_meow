function New-AnimationPlayer {
    param(
        [hashtable]$States,
        [string]$InitialState = 'idle'
    )

    $player = [pscustomobject]@{
        States = $States
        CurrentState = $InitialState
        CurrentFrameIndex = 0
        FrameElapsed = 0.0
    }

    $player | Add-Member -MemberType ScriptMethod -Name SetState -Value {
        param([string]$NextState)

        if ($this.CurrentState -eq $NextState) {
            return
        }

        $this.CurrentState = $NextState
        $this.CurrentFrameIndex = 0
        $this.FrameElapsed = 0.0
    }

    $player | Add-Member -MemberType ScriptMethod -Name GetCurrentFrame -Value {
        $state = $this.States[$this.CurrentState]
        $state.Frames[$this.CurrentFrameIndex]
    }

    $player | Add-Member -MemberType ScriptMethod -Name Step -Value {
        param([double]$DeltaSeconds)

        $state = $this.States[$this.CurrentState]
        if ($state.Frames.Count -le 1 -or $state.Fps -le 0) {
            return $false
        }

        $this.FrameElapsed += $DeltaSeconds
        $frameDuration = 1.0 / $state.Fps
        $frameChanged = $false

        while ($this.FrameElapsed -ge $frameDuration) {
            $this.FrameElapsed -= $frameDuration
            $this.CurrentFrameIndex++

            if ($this.CurrentFrameIndex -ge $state.Frames.Count) {
                if ($state.Loop) {
                    $this.CurrentFrameIndex = 0
                }
                else {
                    $this.CurrentFrameIndex = $state.Frames.Count - 1
                }
            }

            $frameChanged = $true
        }

        $frameChanged
    }

    $player
}

Export-ModuleMember -Function New-AnimationPlayer
