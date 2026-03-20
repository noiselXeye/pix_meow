function Get-RandomUnit {
    Get-Random -Minimum 0.0 -Maximum 1.0
}

function Get-RandomInRange {
    param([double[]]$Range)
    $min = [double]$Range[0]
    $max = [double]$Range[1]
    $min + (Get-RandomUnit * ($max - $min))
}

function New-BehaviorController {
    param(
        [pscustomobject]$Config,
        [double]$InitialX,
        [double]$MinX,
        [double]$MaxX
    )

    $state = [pscustomobject]@{
        Config = $Config
        CurrentState = 'idle'
        PositionX = $InitialX
        VelocityX = 0.0
        MinX = $MinX
        MaxX = $MaxX
        StateElapsed = 0.0
        StateDuration = Get-RandomInRange $Config.Behavior.IdleDecisionSeconds
        ForceVisualRefresh = $true
    }

    $state | Add-Member -MemberType ScriptMethod -Name SetBounds -Value {
        param([double]$MinX, [double]$MaxX)
        $this.MinX = $MinX
        $this.MaxX = $MaxX
        $this.PositionX = [Math]::Min($this.MaxX, [Math]::Max($this.MinX, $this.PositionX))
    }

    $state | Add-Member -MemberType ScriptMethod -Name EnterIdle -Value {
        $this.CurrentState = 'idle'
        $this.VelocityX = 0.0
        $this.StateElapsed = 0.0
        $this.StateDuration = Get-RandomInRange $this.Config.Behavior.IdleDecisionSeconds
        $this.ForceVisualRefresh = $true
    }

    $state | Add-Member -MemberType ScriptMethod -Name EnterSleep -Value {
        $this.CurrentState = 'sleep'
        $this.VelocityX = 0.0
        $this.StateElapsed = 0.0
        $this.StateDuration = Get-RandomInRange $this.Config.Behavior.SleepDurationSeconds
        $this.ForceVisualRefresh = $true
    }

    $state | Add-Member -MemberType ScriptMethod -Name EnterWalk -Value {
        param([string]$Direction)

        $speed = [double]$this.Config.BaseMovementSpeed
        $this.CurrentState = $Direction
        $this.VelocityX = if ($Direction -eq 'walk_left') { -$speed } else { $speed }
        $this.StateElapsed = 0.0
        $this.StateDuration = Get-RandomInRange $this.Config.Behavior.WalkDurationSeconds
        $this.ForceVisualRefresh = $true
    }

    $state | Add-Member -MemberType ScriptMethod -Name HandleClick -Value {
        if ($this.CurrentState -eq 'sleep') {
            $this.EnterIdle()
        }
        else {
            $this.EnterIdle()
            $this.StateDuration = 0.8
        }
    }

    $state | Add-Member -MemberType ScriptMethod -Name ChooseNextFromIdle -Value {
        $roll = Get-RandomUnit
        $sleepChance = [double]$this.Config.Behavior.SleepChanceFromIdle
        $continueIdleChance = [double]$this.Config.Behavior.ContinueIdleChance

        if ($roll -lt $sleepChance) {
            $this.EnterSleep()
            return
        }

        if ($roll -lt ($sleepChance + $continueIdleChance)) {
            $this.EnterIdle()
            return
        }

        $spaceLeft = $this.PositionX - $this.MinX
        $spaceRight = $this.MaxX - $this.PositionX

        if ($spaceLeft -lt 10 -and $spaceRight -lt 10) {
            $this.EnterIdle()
        }
        elseif ($spaceLeft -lt 10) {
            $this.EnterWalk('walk_right')
        }
        elseif ($spaceRight -lt 10) {
            $this.EnterWalk('walk_left')
        }
        else {
            $direction = if ((Get-RandomUnit) -lt 0.5) { 'walk_left' } else { 'walk_right' }
            $this.EnterWalk($direction)
        }
    }

    $state | Add-Member -MemberType ScriptMethod -Name Step -Value {
        param([double]$DeltaSeconds)

        $this.StateElapsed += $DeltaSeconds
        $positionChanged = $false
        $stateChanged = $false

        if ($this.CurrentState -like 'walk_*') {
            $nextX = $this.PositionX + ($this.VelocityX * $DeltaSeconds)
            $clampedX = [Math]::Min($this.MaxX, [Math]::Max($this.MinX, $nextX))
            if ([Math]::Abs($clampedX - $this.PositionX) -gt 0.01) {
                $this.PositionX = $clampedX
                $positionChanged = $true
            }

            if ($clampedX -eq $this.MinX -or $clampedX -eq $this.MaxX) {
                $this.EnterIdle()
                $stateChanged = $true
            }
        }

        if (-not $stateChanged -and $this.StateElapsed -ge $this.StateDuration) {
            switch ($this.CurrentState) {
                'idle' {
                    $this.ChooseNextFromIdle()
                    $stateChanged = $true
                }
                'sleep' {
                    $this.EnterIdle()
                    $stateChanged = $true
                }
                default {
                    $this.EnterIdle()
                    $stateChanged = $true
                }
            }
        }

        [pscustomobject]@{
            State = $this.CurrentState
            X = $this.PositionX
            PositionChanged = $positionChanged
            StateChanged = $stateChanged
            ForceVisualRefresh = $this.ForceVisualRefresh
        }
    }

    $state | Add-Member -MemberType ScriptMethod -Name ConsumeVisualRefresh -Value {
        $value = $this.ForceVisualRefresh
        $this.ForceVisualRefresh = $false
        $value
    }

    $state
}

Export-ModuleMember -Function New-BehaviorController
