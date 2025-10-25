}xit 1

    eloyment"m Dep vor deProblemenannten hebe die geitte ber "Bte-LogErro   Wrien"
 ems ProblationErrort $Validlagen michlgesfehalidierung ogError "Vte-L   Wri} else {
  🚀"
ion!atgrI MiSP.NET APr Aeit füberst loyment icess "Depucte-LogS    Wri""
-Host 
    Write"
te Umgebungünschdie gewin  4. Deploye "   t    Write-Hos
 ion" Konfiguraterpp mit neulutter Ae die F. Bau"    3Host 
    Write-/health"piUrl $AestWebRequke- InvoI:ie APte d   2. Tes-Host " te
    Wri-d"pose up : docker-comie Serviceste d   1. Starst "   Write-Ho
  chritte:" "Nächste SfoLogIn
    Write-Host ""Write-rt"

    alisieon ist aktuatigurr App-KonfiFlutteccess "✅  Write-LogSu"
   undeneiten gefn-Abhängigkn8✅ Keine  "uccessgSrite-Lo"
    Wrhandenion ist voatKonfigurI-SP.NET APss "✅ Acete-LogSucWri"  
     ist korrektonfiguration "✅ Nginx-KogSuccess-Ltet"
    Wri ist korrekurationfig Docker-Kon"✅ccess ite-LogSuWr  q 0) {
  onErrors -etiif ($ValidaCyan

groundColor ===" -Fore=====================================t "=======rite-Hoshlossen"
Wabgescierung alidployment-V "DenfoLogIrite-lor Cyan
WndCo -Foregrou=========="=====================================Host ""
Write-ite-Host "ung
Wrsssammenfa

# 10. Zu"
}n (optional)ion gefundenfigurattes-Kouberne"Keine Knfo -LogIWriteelse {
    
} lidiert"varation onfigu-K"Kubernetescess te-LogSuc Wri{
   ound) 
if ($K8sF}
  }
  
       }rrors++
 tionE     $Valida"
       unden!efe gn $K8sFil ieferenzenn-RogError "n8rite-L           W") {
 "n8nh ntent -matcsCo ($K8   ifRaw
     $FullPath -t-Content tent = Ge $K8sCon      renzen
 auf n8n-Refe    # Prüfe   
    
       $true =$K8sFound     "
   nfundee -Leaf) geath $K8sFil"$(Split-PogSuccess      Write-Lth) {
   llPa$Fu (Test-Path e
    ift $K8sFilooProjectRoin-Path $th = J   $FullPaFiles) {
 $K8s8sFile in reach ($K
fond = $false)

$K8sFou"
ress.yaml"k8s\ing
    ,ap.yaml"onfigm\cs    "k8.yaml",
\service "k8s   ",
ment.yamlploys\de"k8= @(
    iles 

$K8sFn..."iguratiotes-Konf Kuberneiereido "9. Valite-LogInfen)
Wrlls vorhandren (fa validieonKonfigurati Kubernetes-# 9.}

"
denht gefun.ps1 nicing "deployogWarne-L   Writlse {
 
} en"ndes1 gefuploy.pdeogSuccess "   Write-Lipt) {
  $DeployScr (Test-Path
ifloy.ps1"oot "deptRProjecath $-PJoinoyScript = pl
$Des..."
ment-Scriptere Deploy"8. ValidiogInfo ren
Write-Lvalidiepts ent-Scriploym

# 8. De
    }
}"urationonfig Flutter-Kenzen inn8n-Referen ralteteine vecess "Krite-LogSuc   Wse {
        } el')"
 es -join ', rencN8nRefeden: $($efuntion gonfiguran Flutter-Knzen iReferehook-te n8n/webveraltelicherweise ning "Mögrite-LogWar W) {
       erencesefif ($N8nR  
    
    }
          }
.Name          $_{
  k") "n8n|webhoomatch tent -$Con  if (
      ame -Rawt $_.FullN= Get-Content    $Contenct {
     -Obje| ForEachdart" "*.ilter  -FterConfigDirut $Flet-ChildItemrences = G    $N8nRefe) {
ConfigDirlutterst-Path $F(Teif fig"
pp\lib\consung_aeiterfas"zot $ProjectRoth -PagDir = JoinConfiutterFltion
$er-Konfiguran Fluttn8n-URLs i veraltete  Prüfe auf
}

#+
    }Errors+$Validation     
   efunden!"ile nicht gfigF"$Con-LogError  Write
        {se eln"
    }f) gefundee -Leah $ConfigFil(Split-Patccess "$-LogSuite
        Wrth) {llPaest-Path $Fu   if (TFile
 oot $ConfigrojectR $PJoin-Path = $FullPath
    les) {ConfigFierin $FluttigFile nfeach ($Coor"
)

fartig_helper.donfonfig\c\lib\cung_appterfass    "zeiart",
fig.d_conment\environb\configpp\liassung_aterfei  "zt",
  config.dar\api_fig\conung_app\libass "zeiterf@(
   = igFiles Confutter..."

$Flionfiguratontter App-Kluere F "7. ValidiLogInfoe-en
Writalidierfiguration vtter App-Kon

# 7. Fluup -d"
}compose mit: docker-API Starte die Info "og-LWrite
    startet)" nicht gelicherweisear (möghbicrre nicht ening "APIarogW   Write-Lch {
 }
} cat   }
    bar"
     cht verfüg ni Check Healthterierillng "DetaLogWarniWrite-         ch {
      } cat     reen
roundColor G" -Foreg, 2))msrationotalDuntent.tlthCo($Hea:Roundh]:r: $([mat        DaueHost "rite-        Wn
    dColor GreeForegrounatus)" -stContent.$($Health Status:        te-Host "       Wrih"
     lgreicfo erealth Check"API H ssucce-LogSrite W       -Json
    ertFromConve.Content | espons $HealthRent =nthCoalt  $He         op
 orAction StErrSec 10 -Timeouthod Get -ealth" -Met "$ApiUrl/hri -Uestke-WebRequnvosponse = IthReHeal  $      ry {
         t   k
Health Checierter aill    # Det   
 "
        chreierfolgPing lth Check eas "API Hccese-LogSu       Writ 200) {
 atusCode -eqgResponse.St$Pinop
    if ( StErrorAction 5 -outSec -Timehod Getng" -Metlth/pipiUrl/heari "$ARequest -UInvoke-Webse = PingRespon
    $ng PiCheckh alt{
    # He

try "chbarkeit...-Errei API"6. Testee-LogInfo uft)
Writlls API läesten (farkeit tI-Erreichba

# 6. AP
} werden"esetzt.env-Datei goder se compor docker- können übeo "DieseWrite-LogInf)"
    oin ', ' -jars $($MissingV-Variablen: Environment"FehlendeLogWarning ite-
    Wr
} else {zt" sind gesetennt-VariablEnvironmelichen forderers "Alle cesWrite-LogSuc0) {
    -eq ount Vars.C ($Missingif}


r
    }vVa += $EnssingVars      $Mi) {
  ($Value)OrEmptylling]::IsNu[strif (  EnvVar)
  ariable($tVironmen:GetEnvnment]:e = [Enviro
    $ValuVars) {uiredEnvVar in $Reqoreach ($Env@()
fsingVars = 

$MisIENCE"
)AUDJWT_  "ER",
    "JWT_ISSU  
",EYRET_KWT_SEC  "JSER",
  
    "DB_UNAME", B_ "DST",
    "DB_HOrs = @(
   VauiredEnv."

$Reqn..blearianment-Viere Enviroalid"5. V-LogInfo iteren
Wrien validriableent-VaonmEnvir

# 5. Errors++
}ion  $Validatnden!"
  e nicht gefukerfilError "DocWrite-Log    else {
  }
} rrors++
  ationE   $Valid     den!"
 gefunage nichte ImCore BasNET ASP."ror -LogEr   Write    else {
  rt"
    }e konfigurie Base ImagNET Core"ASP.s ccesWrite-LogSu      ") {
  net\.com/dot.microsoftcr\-match "mt enckerContif ($Do -Raw
    rFilecke $Doent-Contnt = Getteon$DockerC
    
    unden"rfile gefckeDoess "-LogSucc{
    WriterFile)  $Docke-Path(Test"
if ilet "DockerfjectRooath $Pro-PFile = Join

$Dockerrfile..."ckee Dolidier Va4.nfo "ogIWrite-Llidieren
rfile va Docke}

# 4.
    }
"
        }gefundencht  -Leaf) niSettingsFileplit-Path $ning "$(Site-LogWar        Wrse {
           } els++
 idationError     $Val    "
   den!gefunLeaf) nicht ingsFile -th $Sett-Pa(Split"$ -LogError Write   
        s.json") {psettingg_api\apassunerf"zeitq le -eingsFi   if ($Sett
         } else {en"
und -Leaf) gefingsFileh $Sett$(Split-Pat"gSuccess    Write-Lo {
     h $FullPath)atest-P  if (TsFile
  oot $Setting$ProjectRJoin-Path ath = llP  $Fuiles) {
  AppSettingsFe in $tingsFileach ($Set
forson"
)
tion.jProducttings.\appseassung_apieiterf,
    "zn".jsoments.Developting_api\appsetsungterfas"zeion",
    ings.jsttappse_api\iterfassung    "zeles = @(
tingsFiet."

$AppS..onfiguratiNET API-Kondiere ASP. ValiLogInfo "3.n
Write-alidieren vKonfiguratio.NET API-. ASP

# 3
}nden"f nicht gefuonginx.prod.cg "ne-LogWarninit  Wr{
  } else "
    }
llständight voguration niconfiitsk-Sicherhetionucg "Prodte-LogWarnin
        Wri} else {den"
    unn gefationfigurtskon-Sicherheiroductio "Puccess Write-LogS       ff") {
_tokens och "serverContent -matginxProd    if ($Ng -Raw
xProdConfint $Ngint-Conte= Get dConten$NginxPro  
    
  "ndengefuod.conf prss "nginx.Succe-Log
    Writenfig) {odCoPr $NginxPath"
if (Test-rod.confinx\nginx.pctRoot "ngPath $Proje = Join-ProdConfignxgi}

$N+
rs+ErroValidationen!"
    $ht gefundonf nicr "nginx.cLogErrorite-   W {
  }
} elsenden"
    gefuration nichtonfiguck Kth Cherning "Healite-LogWa     Wr   
lse {
    } een"efundion gatck Konfiguralth Checcess "HeWrite-LogSu     
   ") { "/healthtent -matchinxCon
    if ($Nggurationeck Konfilth Ch Hea# Prüfe
      }
      
rrors++onEdati     $Vali"
   nden!ht gefuation nicgury-Konfi-Prox"APIor e-LogErr      Writ} else {
  den"
    on gefunguratixy-Konfirocess "API-PSucoge-L      Writ) {
  ssung_api"eiterfat -match "zntenif ($NginxCo
    figurationxy-Kon-ProPrüfe API #    -Raw
    
igFile NginxConfent $et-Contontent = G$NginxC  
    n"
  nf gefundenginx.coccess "rite-LogSu
    W) {nxConfigFile$Ngih atTest-Pnf"
if (nx.coginx\ngictRoot "nth $ProjeJoin-PaonfigFile = xCin
$Ngen..."
onfigurationNginx-Kere ValidiInfo "2. e-Logeren
Writ validitiononfigura2. Nginx-K
}

#  gefunden"ml nichtrod.yompose.p-cockerrning "dogWa  Write-L{
    }
} else .yml"
  roder-compose.p dockeferenzen in-Rne n8ns "KeiLogSucces  Write- {
          } elsenErrors++
Validatio       $!"
 enyml gefundose.prod.r-compzen in dockeeferenn-RError "n8Write-Log      8n") {
  t -match "nodConten($DockerPr
    if awmposeProd -R$DockerCotent Content = Get-ockerProdCon 
    $D   efunden"
e.prod.yml g-composer "dock-LogSuccess  Write
  ) {oseProdmpth $DockerCof (Test-Pa
i.yml"rod-compose.pdockertRoot "Path $Projecin-Prod = JoseockerCompo
}

$Drors++idationErVal $"
    gefunden!.yml nicht-compose"docker-LogError 
    Write }
} else {
   ++tionErrors $Valida!"
       fundenicht gece ngreSQL ServiError "Post Write-Loge {
          } elsert"
  konfiguriviceSQL SergrePostss "ceLogSuce-rit       W") {
 esstgrpoatch "ontent -mrCcke
    if ($DoServicegreSQL  Prüfe Post    #
    
ors++
    }Errion  $Validat    "
  funden!t gece nich API Servir "ASP.NET-LogErroite
        Wr} else {    rt"
guriekonfi Service NET APISP.cess "ALogSucite-
        Wr") {pissung-a "zeiterfatent -matcherCon  if ($Dock
  PI Servicefe ASP.NET A
    # Prü }
    ml"
   -compose.yen in dockern-Referenzne n8ccess "KeiWrite-LogSu  
          } else {rors++
ionEr   $Validat
      gefunden!"se.ymlcompodocker-erenzen in "n8n-RefogError  Write-L       n8n") {
ch " -matontentockerCf ($Dnzen
    iere auf n8n-Refrüfe P  #
    
  woseFile -RaerCompnt $DockConteet-t = GkerContenDoc
    $  n"
  .yml gefundecomposess "docker-ogSucceite-L) {
    WrposeFileerComPath $Dock
if (Test-mpose.yml""docker-coctRoot rojeh $P = Join-PatposeFileDockerCom

$onen..."Konfiguratir-e Docke1. Validiernfo "ite-LogIieren
Wrration valid-Konfigu Docker 1.0

# = ionErrors$Validat"

rojectRootRoot: $P"Projekt--LogInfo 
Writel"ApiUr"API URL: $e-LogInfo rit
Went"g: $Environmbunt für UmgeDeploymenere  "ValidifoInWrite-LogcriptDir

arent $Sath -P-Pt = SplitooProjectRPath
$and.MyCommon.ticayInvo $M-Parenth Split-PattDir = 

$Scripor CyandColoun=" -Foregr============================================ost "==n
Write-Hyaolor CegroundC" -ForGet-Date) $(st "Datum:ite-Hoan
Wrolor CyoregroundC -Fdation ==="ali VDeploymentssung API = Zeiterfa"==Write-Host 
ngieru# Hauptvalidrror
}

 $Colors.EoroundColge" -Foregrssa$MeR] ost "[ERRO
    Write-Hssage)g]$Metrin([s   paramor {
 ogErr Write-Lonncti}

fug
rs.WarninColor $Coloegroundor" -FagessARNING] $Me[WHost "te-ri)
    Wg]$Messageam([strin {
    parogWarningrite-Lction Ws
}

funs.Succesolor $ColorndC-Foregrouge" CESS] $Messa"[SUCite-Host     Wrsage)
estring]$M([sramss {
    pate-LogSuccetion Wri

funcs.Info
}lorndColor $Coou-Foregrsage" Mes "[INFO] $te-HostWrissage)
    g]$Mearam([strinfo {
    p-LogInnction Write
fuRed"
}
or = "rr"
    E "Yellowg = Warnin"
   = "Greeness ucc   S"
 "Bluenfo =  = @{
    IColors Output 
$ben für)

# Faropment"
vel "dent =g]$Environme    [strin8080",
/localhost: = "http:/ApiUrlg]$   [strin
 am(

parindowsf Wation aut-Konfigurenoym-DeplP.NET APIert die AS# Validill)
 (PowerSheg APIeiterfassunScript für Zation Valident loymDep# 