Scriptname MMEOStimIntegration Hidden

; The standalone P+ build only needs the shared pair check.
Bool Function ValidatePairForCommit(Actor[] actors, Bool diagnostic = False, Bool requireOStimVerification = False, String context = "") Global Native
