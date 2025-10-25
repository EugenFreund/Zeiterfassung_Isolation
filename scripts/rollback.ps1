n! 🔄"
}sse abgeschlolgreichk erfoRollbacss "ucce-LogS   Write""
 rite-Host  W  
   Tag"
  entBackup-api:$currassungerfzeitls: gesichert age Version     Vorheri"te-Host "
    Wri$BackupTagng-api:terfassu: zeillte Versionrhergeste "    Wiedeite-Host    Wrnen:"
tioack-Informaing "Rollbite-LogWarn    Wr ""
Write-Host    
    lback"
Rol über den am Teasre dnformiet "    3. Iite-Hos
    Wralth"Url/heaseequest $ApiBvoke-WebR: In APIie d Testet "    2.osrite-H"
    Wle logs -fComposeFiDockere -f $composr-ogs: dockeache die L1. Überw  e-Host "   Writ  
 tte:"ächste SchriogInfo "Ne-L
    Writ""ite-Host  Wr
   g"
    pTakuntBacals: $curreert  gesichelle Versionktuess "✅ Ate-LogSucc"
    WrikupTag: $BacVersionrgestellte  WiederhegSuccess "✅e-Lo    Writ"
ronmentebung: $Envi"✅ Umgs cesgSucWrite-Lo"
    führtgeurcholgreich dback erf "✅ RollgSuccessite-Lo
    Wr"
} else {führenecks durch Health Cht "    5.ite-Hos
    Wrrten"-Version sta Backupices mit"    4. Servt ose-H    Writ"
agpTBacku: $erherstellenmage wied-I   3. Backupite-Host " "
    Wrtoppenrvices s2. Se"    -Host ite Wr
   hern"ckup sicsion als Ba Verlle. Aktuet "    1-Hos   Write"
 rchführen:ionen dunde Aktwürde folge"Rollback te-LogInfo n"
    Wrienommerungen vorgne Ändeeien - k abgeschloss "DRY RUNte-LogInfo) {
    WriDryRun

if ($olor Cyan-ForegroundC====" ======================= "=======
Write-Hostn"ossek abgeschl "RollbacfogInte-LoCyan
Wrir dColoounoregr=====" -F==========================="==Write-Host  ""
ost-HWrite
fassungZusammenollback-}

# R    }
h"
s erfolgreicstTeRollback-st-ss "Alle Po-LogSucceWrite      {
  else 
    } e logs"eFilerComposckse -f $Doer-compoogs: docke LÜberprüfe diarning "LogW    Write-  "
  genchlaehlgests sind fRollback-Test-Posor "Einige Write-LogErr      ) {
  ledstsFai  if ($Te}
    
   }
    
       rue= $tTestsFailed   $    ))"
      Messagexception. ($($_.E$Endpointagen: hlgesceck fehlealth ChLogError "He-       Writ   {
  ch      } cat     }
          $true
Failed = sts    $Te           sCode))"
 onse.Statuspnt ($($Res: $Endpoitaturteter Srwa Check unealthWarning "Hee-LogWrit             e {
    els         }  ndpoint"
 : $Eeichheck erfolgr "Health CgSuccessWrite-Lo        
         { 200) -eqtusCodeonse.StaResp ($        if
    toption SAcc 10 -ErroroutSe -Time -Method Getdpoint"rl$En$ApiBaseU-Uri "est equWebRvoke- Insponse =  $Re   
            try { {
   nts)ealthEndpoidpoint in $H ($Enchorea   flse
    
 iled = $fastsFa  
    $Te   )
  
 th/ready" "/heal    
   lth",     "/hea,
   ng""/health/pi   
     oints = @(thEndp    $Healeck Tests
ealth Ch# H 
    
    }
   m" }erfassung.coeit.zs://api"httpn" { tio  "produc  }
    ung.com" eiterfassg-api.zginps://sta" { "httstaging   "   8080" }
  ocalhost://l"http:pment" { velo "de   {
    ) vironment($Enh  switcpiBaseUrl =g
    $Abunmge Uaufrend basiePI Base URL   # Ae {
  
} elsausführen"ests llback-T Post-RoWürdeDRY RUN] o "[LogInf
    Write-DryRun) {if ($."

..rchts duck-TesRollbahre Post-nfo "6. FüogIWrite-LTests
st-Rollback-
}

# Po)le ($truewhi}     }
          exit 1
         igt"
 hädp-Image bescBackudas t rweise is"Möglicherror Write-LogE      
      llback"aft nach RoPI-Bereitschauf A Warten out beimTime"Error e-Logrit   W   {
       Time)-ge $MaxWaitElapsedTime   if ($
        }
              ekunden)"
axWaitTime STime/$M ($ElapsedI...rte auf APLogInfo "Wa  Write-        {
  } catch        
  }       reak
             b
       ereit"h Rollback bI ist nacccess "APrite-LogSu           W{
     eq 200) ode -tusCsponse.Sta ($Re       if    Stop
  rActionSec 5 -Erro-TimeoutMethod Get /ping" -alth/heUrliBaset -Uri "$Ap-WebRequesnse = Invokepo $Res           y {
     tr  
       
  al$WaitInterv= edTime +$Elaps        nterval
 $WaitIt-Sleep      Staro {
   
    d    }
    }
ssung.com".zeiterfahttps://apin" { "ctio   "produ" }
     ung.com.zeiterfassaging-api"https://st" { ng "stagi     0" }
  808//localhost:http:t" { "evelopmen       "dent) {
 ronm$Envitch (aseUrl = swi $ApiB   f Umgebung
asierend auURL b# API Base 
    e = 0
    Timlapsed$E    en
und  # 5 Sek 5 rval =nte $WaitIen
   0  # 2 Minut= 12tTime     $MaxWai} else {

ten" warereitschaftuf Service-BRUN] Würde aInfo "[DRY  Write-Logun) {
   ryRif ($D."

itschaft..ice-Bere Servte auf"5. War-LogInfo aft
Writee-Bereitschervic Sarte auf# W  }
}

xit 1
       ege)"
   tion.Messaxcep($_.Evices: $ Sererarten dbeim StFehler ogError "     Write-L{
      catch 
 et"
    }tartion geskup-Verses mit Bacs "ServicLogSuccesWrite-         
     }
    it 1
      ex          
  ervices" Sder Starten hler beimFerror "Write-LogE          e 0) {
  XITCODE -nTEif ($LAS-d
        oseFile up DockerCompmpose -f $ocker-co   dy {
      tr {
    elsen"
} startesionackup-Verices mit Brv] Würde Se"[DRY RUNo gInf-Lo
    Write { ($DryRun)
ifsion..."
ckup-Vermit BaServices Starte "4. Info te-Logen
Writart-Version smit BackupServices 
# }
}
xit 1
         ee)"
   on.Messagtiep($_.ExcImages: $s Backup-erstellen de Wiederhr beim "FehleLogError  Write-ch {
      
    cat
    }gestellt"rherage wiedeup-Imccess "BackgSuLoWrite-
            }
    
        it 1 ex           s"
Backup-Imageellen des herstiederim Wehler beError "FWrite-Log   {
         E -ne 0) XITCOD  if ($LASTE
      i:current"assung-apiterfupTag" "ze$Backssung-api: "zeiterfa tagdocker    {
        try else {
 
}"rent taggenage als curackup-ImUN] Würde B[DRY Ro "rite-LogInf {
    WryRun)"

if ($Dher...er iedn wsioackup-Ver"3. Stelle Bfo rite-LogInen
W taggentls currmage a Backup-I }
}

#  1
     exit 
    )"ageMess_.Exception.ces: $($ervioppen der Sbeim St "Fehler -LogError   Write
         catch {  }
toppt"
  ervices ges"SogSuccess   Write-L            
     }
it 1
         ex        "
rvicesSeder eim Stoppen hler bgError "Ferite-Lo        W
    ) {DE -ne 0CO($LASTEXIT    if e down
    omposeFilrCcke$Docompose -f r-     docke  jectRoot
 ocation $Pro   Set-Lry {
     e {
    t"
} elsstoppenices  ServrdeRY RUN] Wü "[Dte-LogInfoWriRun) {
    ($Dry."

if  Services..pe"2. Stopo Infe-LogWritoppen
stServices 
# n"
}
herrsion sictuelle VeakWürde RY RUN]  "[Dite-LogInfo  Wr {
     }
} elset 1
  exi   
    ge)"n.Messa$_.Exceptio Version: $(er aktuellenhern dler beim Sicor "Fehe-LogErr        Writ catch {

    }
   pTag"cku$currentBachert als: sion gesierAktuelle Vs "-LogSuccesite      Wr     
     }
         exit 1
           sion"
Veruellen  aktn der Sicherhler beimgError "Fe-Lo    Write    0) {
    -ne TEXITCODE ($LAS  if      
 pTag"currentBackussung-api:$erfa "zeitapi:currentiterfassung-zetag docker     
        try {
    
s')"Mdd-HHmms 'yyyyM -Format(Get-Datek-$acpre-rollb= "BackupTag rrentcu  $"
    
  ackup...s B Version alere aktuelle1. Siche-LogInfo "  WritRun) {
  Dryf (-not $)
iunnicht DryRlls hern (fakup sic als Bacles Image Aktuel   }
}

#it 0
   ex
      ebrochen"ollback abg"RogInfo te-L    Wri   ja") {
  "nenfirmation -($co if "
   ? (ja/nein)ahrenfortften Sie MöchRead-Host "mation = fircon    $"
    
"Host     Write-llow
undColor YeoregroupTag" -Fp Tag: $BackBackuHost "    Write-llow
ndColor Yeouegr" -Fortnmenung: $Envirogebe-Host "Um
    Writsetzen!"rsion eraktuelle Ved die Rollback wir"ACHTUNG: gWarning e-Loit""
    Wre-Host {
    Writ) unyR-not $Drd e -an $Forcif (-notForce)
ei - (außer btsabfragerhei
# Sicheexit 1
}
"
    ge)essan.Mxceptios: $($_.Eup-Image Backesüfen dler beim Pr"Fehor rrogEte-LWri
    }
catch {"
upTagg-api:$Backterfassunnden: zeiImage gefuBackup- "e-LogSuccess  Writ 
        }
it 1
 ex
        en" anzuzeigare Backupsverfügbkups um nde -ListBacnfo "Verwete-LogI       WrikupTag"
 pi:$Bacterfassung-afunden: zeige nicht geImaackup-"BogError     Write-Ls) {
    eExist-not $imag
    if (
    ag } $BackupT{ $_ -eqhere-Object  | WTag}}"ormat "{{.g --fupTag-api:$Backeiterfassunker images zs = docExist
    $image
try {tistierage ex-ImupackPrüfe ob B
# xit 1
}
"
    eigen.ups anzuzeügbare BackerfBackups um vnde -Listlich. Verwerderst erfoag ikup Trror "Bacite-LogE Wr  upTag) {
 not $Backieren
if (-validkup Tag }

# Bacxit 0
   
    e
    }
 )"geeption.Messaxcges: $($_.Eup-Ima Backen derm Auflist"Fehler beiLogError    Write-   
  tch { }
    ca
   
        }den"mages gefune Backup-Ining "KeinLogWarite- Wr          {
  se   } el           }
     
 or WhiteroundColoregmage -Ft $ie-Hosrit          W {
      es)upImage in $back ($imagreachfo            llow
Yer ndColoegrouor" -F------"---`t`t`t-- -Host    Writeow
        YellundColor " -Foregrott`t`tErstellg`st "TaHote- Wri   
        ""Host rite-        W
    ages) { ($backupIm  if             
ckup-" }
 "bach mat$_ -bject { here-OAt}}" | W.Createdg}}\t{{able {{.Ta--format "tssung-api ges zeiterfacker imas = do$backupImage{
           try   
 
  es:"kup-Imagare BacrfügbogInfo "Vete-L) {
    WriupsstBack$Liif (en
istfle Backups aubarerfüg" }

# Ve.ymlcker-compos"do" } else { ymlrod.ompose.p-cdocker { "tion")q "produc -eironment$Envle = if (oseFierCompen
$Docktimme bespose Filocker Com
# DtDir
rent $Scrip-Pa Split-Path Root =
$Projectand.Pathation.MyCommyInvocarent $Mth -Pit-PaptDir = Spl

$ScriColor CyanregroundFo" -================================="=rite-Host r Cyan
WColo -Foregroundnt"ronmeng: $Envi"Umgebust ite-Hor Cyan
WrColooreground" -Ft-Date): $(Ge "Datume-HostCyan
WritoundColor  -Foregr=="ack =API Rollbsung aseiterf "=== Z
Write-Hostackptrollb
}

# Hauolors.ErrorundColor $C" -ForegrogessaOR] $Me"[ERRrite-Host )
    Wg]$Messagetrin param([s
   gError {e-Loction Writ
funarning
}
s.WColorolor $undCroForegMessage" - $NING]ost "[WAR   Write-He)
 Messagng]$ri  param([stning {
  ogWartion Write-L

func.Success
}rsolo$CndColor egrouage" -ForCESS] $Messst "[SUCHoite-  Wrssage)
  ring]$Meam([st  par  gSuccess {
ion Write-Lo
}

funct$Colors.Infolor Cond" -ForegrouMessaget "[INFO] $ Write-Hos   sage)
ring]$Mes   param([sto {
 rite-LogInfunction W

f"
}= "Red
    Error ow"g = "Yell   Warnin"Green"
 cess =    Sucue"
  = "Bl  Infors = @{
  tput
$Colo Ou Farben fürun
)

#tch]$DryRwi,
    [srceswitch]$Fo [
   ups,h]$ListBacktc [swi= "",
   ackupTag string]$B   
    [
 ent,ironmnvg]$Erin  [stion")]
  uctg", "prodint", "stagmendevelopt(" [ValidateSe$true)]
   andatory=Parameter(M    [ram(
h

paon durc Versienherig vorck zu einerRollbaührt einen  API
# Fungterfassr Zeicript füllback S# Ro