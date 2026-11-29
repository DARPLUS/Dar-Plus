import fs from 'node:fs/promises';
import path from 'node:path';
import { Presentation, PresentationFile } from 'file:///C:/Program%20Files/WindowsApps/OpenAI.CodexPrimaryRuntime.v26-1123-915-0_26.1123.915.0_x64__3k8sg7r9htsxt/dependencies/node/node_modules/@oai/artifact-tool/dist/artifact_tool.mjs';

const ROOT = 'C:/Users/lenovo/Desktop/portfolio/Dar-Plus';
const BUILD = path.join(ROOT, 'presentations/_build_private');
const OUT = path.join(ROOT, 'presentations');
const FINAL = path.join(OUT, 'DAR_PLUS_Passeport_Maison_Business_Plan.pptx');
const W = 1280, H = 720;
const C = {
  ink: '#0B2927', ink2: '#123C38', teal: '#087F73', teal2: '#0D5E57',
  mint: '#B7E8D2', mint2: '#DDF4E8', cream: '#F7F5EF', paper: '#FFFFFF',
  text: '#163330', muted: '#55716B', coral: '#F17C5B', gold: '#E8B85A',
  line: '#D5E2DC', red: '#C8574C', pale: '#EAF1EC', gray: '#EDF0ED',
};
const FONT = 'Arial';
const coverPhoto = new Uint8Array(await fs.readFile(path.join(ROOT,'assets/images/slide_1_photo.png')));

function shape(slide, x, y, w, h, fill='none', radius=0, line='none', lineWidth=0) {
  return slide.shapes.add({
    geometry: radius ? 'roundRect' : 'rect',
    position: { left:x, top:y, width:w, height:h },
    fill,
    line: { style:'solid', fill:line, width:lineWidth },
    ...(radius ? { borderRadius:radius } : {}),
  });
}
function txt(slide, text, x, y, w, h, opts={}) {
  const s = slide.shapes.add({
    geometry:'textbox',
    name: opts.name,
    position:{left:x,top:y,width:w,height:h},
    fill:'none', line:{style:'solid',fill:'none',width:0},
  });
  s.text = String(text);
  s.text.style = {
    fontFamily: FONT,
    fontSize: opts.size ?? '18pt',
    color: opts.color ?? C.text,
    bold: opts.bold ?? false,
    alignment: opts.align ?? 'left',
    verticalAlignment: opts.valign ?? 'top',
    wrap: true,
  };
  return s;
}
function line(slide, x, y, w, color=C.line, h=2) { shape(slide,x,y,w,h,color); }
function title(slide, kicker, heading, n, dark=false) {
  txt(slide,kicker.toUpperCase(),68,42,920,24,{size:'10pt',bold:true,color:dark?C.mint:C.teal});
  txt(slide,heading,68,78,1120,66,{size:'30pt',bold:true,color:dark?C.paper:C.ink});
  line(slide,68,153,1144,dark?'#35605A':C.line,1);
  txt(slide,String(n).padStart(2,'0'),1168,42,44,24,{size:'11pt',bold:true,color:dark?C.mint:C.teal,align:'right'});
}
function footer(slide, n, dark=false) {
  txt(slide,'DAR PLUS  /  PLAN DE START-UP',68,681,460,18,{size:'8pt',bold:true,color:dark?'#A7C5BC':C.muted});
  txt(slide,String(n).padStart(2,'0'),1164,681,48,18,{size:'8pt',bold:true,color:dark?'#A7C5BC':C.muted,align:'right'});
}
function addNote(slide, lines) { slide.speakerNotes.text = [...lines,'Mise en scène Canva conseillée : transition Dissolution courte; faire apparaître les étapes ou lignes du tableau une à une.'].join('\n'); }
function bodySlide(p, kicker, heading, n, dark=false) {
  const s=p.slides.add(); s.background.fill=dark?C.ink:C.cream; title(s,kicker,heading,n,dark); footer(s,n,dark); return s;
}
function label(slide, text, x, y, color=C.teal, width=300) {
  txt(slide,text.toUpperCase(),x,y,width,20,{size:'9pt',bold:true,color});
}
function table(slide, values, x,y,w,h, options={}) {
  const rows=values.length, cols=values[0].length;
  const t=slide.tables.add({rows,columns:cols,left:x,top:y,width:w,height:h,values});
  t.borders.assign({style:'solid',fill:options.border??C.line,width:1});
  t.styleOptions={headerRow:true,bandedRows:false};
  for(let r=0;r<rows;r++) for(let c=0;c<cols;c++) {
    const cell=t.getCell(r,c);
    cell.fill = r===0 ? (options.headerFill??C.ink2) : (r%2===0 ? (options.altFill??'#F0F3EF') : (options.fill??C.paper));
    try {
      cell.text.style={fontFamily:FONT,fontSize:r===0?'11pt':'11pt',bold:r===0,color:r===0?C.paper:(options.text??C.text),verticalAlignment:'middle'};
    } catch {}
  }
  return t;
}

const p=Presentation.create({slideSize:{width:W,height:H}});

// 1 — Cover
{
  const s=p.slides.add(); s.background.fill=C.ink;
  shape(s,0,0,720,H,C.ink);
  s.images.add({blob:coverPhoto,contentType:'image/png',alt:'Artisan intervenant sur un équipement domestique, visuel déjà utilisé dans DAR PLUS',fit:'cover',crop:{left:0,top:0.14,right:0,bottom:0.13},position:{left:760,top:0,width:520,height:720}});
  shape(s,760,0,520,H,'#0B292733');
  txt(s,'DAR PLUS',68,56,300,28,{size:'14pt',bold:true,color:C.mint});
  line(s,68,102,70,C.coral,4);
  txt(s,'Le passeport\nintelligent\nde la maison',68,152,640,244,{size:'43pt',bold:true,color:C.paper});
  txt(s,'Du dépannage ponctuel à l’entretien\npréventif, fiable et traçable',72,425,590,90,{size:'22pt',color:'#D5E7E0'});
  txt(s,'Projet de start-up technologique  •  Tunisie',72,588,560,28,{size:'13pt',bold:true,color:C.mint});
  txt(s,'Sirine Rezgui  ·  Yasmine',72,625,560,22,{size:'11pt',color:'#A7C5BC'});
  addNote(s,['Présentation de projet — novembre 2026.','Le visuel de couverture provient des ressources existantes de DAR PLUS.']);
}

// 2 — Executive summary
{
  const s=bodySlide(p,'01 · Concept','Une maison suivie, pas seulement dépannée',2,true);
  txt(s,'DAR PLUS relie chaque logement à son historique d’entretien, à des professionnels vérifiés et à des rappels utiles.',68,190,1030,95,{size:'25pt',bold:true,color:C.paper});
  const xs=[68,456,844], heads=['MÉMOIRE','PRÉVENTION','CONFIANCE'];
  const desc=[
    'Un passeport numérique conserve les équipements, interventions, devis et garanties du logement.',
    'Un calendrier recommande les bons gestes avant la panne, selon l’équipement et son usage.',
    'Un professionnel qualifié reçoit un brief clair, chiffre son intervention et laisse une trace vérifiable.',
  ];
  xs.forEach((x,i)=>{txt(s,`0${i+1}`,x,358,72,54,{size:'28pt',bold:true,color:C.coral});label(s,heads[i],x,423,C.mint,310);txt(s,desc[i],x,453,320,104,{size:'16pt',color:'#D5E7E0'});});
  line(s,68,580,1040,'#35605A',1);
  txt(s,'La différence : DAR PLUS conserve le contexte du logement entre deux interventions.',68,602,1080,38,{size:'17pt',bold:true,color:C.mint});
  addNote(s,['Proposition de valeur à tester, pas une fonctionnalité déjà livrée.','L’innovation combine historique structuré, triage assisté et prévention; l’IA ne remplace ni devis ni diagnostic du professionnel.']);
}

// 3 — Product concept / innovation
{
  const s=bodySlide(p,'02 · Innovation','Le Passeport Maison DAR PLUS',3,false);
  txt(s,'Un carnet de santé du logement qui transforme chaque intervention en donnée utile pour la suivante.',68,180,970,52,{size:'19pt',bold:true,color:C.ink});
  const steps=[
    ['01','DÉCRIRE','Le client ajoute l’équipement, la pièce, l’âge approximatif et une photo ou un message vocal.'],
    ['02','COMPRENDRE','Le triage assisté classe le besoin, repère l’urgence et prépare les questions utiles.'],
    ['03','AGIR','DAR PLUS propose un pro vérifié, un créneau disponible et un devis explicite.'],
    ['04','APPRENDRE','L’intervention, la pièce changée et la garantie alimentent le passeport et les rappels.'],
  ];
  steps.forEach((a,i)=>{
    const x=68+i*292;
    txt(s,a[0],x,278,72,48,{size:'25pt',bold:true,color:C.teal});
    line(s,x,335,236,i===0?C.coral:C.teal,3);
    label(s,a[1],x,359,C.teal,250);
    txt(s,a[2],x,393,236,130,{size:'14pt',color:C.text});
  });
  shape(s,68,558,1138,70,C.mint2,12);
  txt(s,'Boucle propriétaire :',90,576,200,26,{size:'12pt',bold:true,color:C.teal2});
  txt(s,'historique → meilleur brief → intervention plus claire → prochaine maintenance mieux anticipée',286,574,890,34,{size:'14pt',bold:true,color:C.ink});
  addNote(s,['Fonctions nouvelles proposées : passeport logement, calendrier préventif et triage vocal/visuel.','Démarrer par des règles explicables et des rappels; entraîner ou intégrer une IA uniquement après collecte consentie et validation des erreurs.']);
}

// 4 — Current state to target
{
  const s=bodySlide(p,'03 · Point de départ','Un socle applicatif réel, une promesse à construire',4,false);
  label(s,'DÉJÀ PRÉSENT DANS LE DÉPÔT',68,189,C.teal,500);
  label(s,'À CONSTRUIRE POUR LA START-UP',670,189,C.coral,510);
  line(s,627,188,1,C.line,400);
  const left=[
    'Flutter + Firebase Auth / Firestore; rôles Client, Pro et Admin',
    'Catalogue, réservations, offres Pro et gestion des disponibilités',
    'Messagerie par réservation, assistant IA et notifications FCM',
    'Console d’administration; paiement présent en mode sandbox',
  ];
  const right=[
    'Fiabiliser App Check, règles d’accès, déploiement et parcours Web',
    'Brancher un prestataire réel et vérifier ses confirmations serveur',
    'Remplacer les métriques démonstration; valider carte et consentement GPS',
    'Créer passeport maison, calendrier préventif et contrôle qualité',
  ];
  left.forEach((v,i)=>{txt(s,'✓',75,235+i*67,28,25,{size:'17pt',bold:true,color:C.teal});txt(s,v,112,232+i*67,470,48,{size:'15pt',color:C.text});});
  right.forEach((v,i)=>{txt(s,'→',680,235+i*67,30,25,{size:'17pt',bold:true,color:C.coral});txt(s,v,718,232+i*67,470,52,{size:'15pt',color:C.text});});
  txt(s,'État établi par revue du dépôt local au 29 novembre 2026; intégration Firebase et parcours réels à valider.',68,580,1100,24,{size:'10pt',color:C.muted});
  addNote(s,['Revue du dépôt actuel : écrans d’offres Pro et disponibilité persistante, chat par réservation, assistant IA et service FCM sont présents dans le code.','Le paiement est explicitement en sandbox dans functions/src/index.ts et payment_service.dart. La carte contient un prototype, à confirmer avant commercialisation.','Le rapport d’avancement fourni est daté du 10 novembre 2026; certaines fonctionnalités ont évolué depuis.']);
}

// 5 — Customer problem hypotheses
{
  const s=bodySlide(p,'04 · Besoin client','Les frictions à vérifier sur le terrain',5,true);
  txt(s,'L’hypothèse centrale',68,190,420,28,{size:'13pt',bold:true,color:C.mint});
  txt(s,'Réparer est souvent une décision prise sous pression; le logement, lui, n’a presque jamais de dossier d’entretien partagé.',68,230,1030,120,{size:'27pt',bold:true,color:C.paper});
  const arr=[
    ['CLIENTS','Difficulté à juger la compétence, comparer les devis et retrouver l’historique.'],
    ['PROFESSIONNELS','Demandes mal décrites, rendez-vous manqués et revenus difficiles à prévoir.'],
    ['GESTIONNAIRES','Interventions dispersées, coûts imprévus et absence de vue par logement.'],
  ];
  arr.forEach((v,i)=>{const x=68+i*386;line(s,x,405,320,i===1?C.coral:C.mint,3);label(s,v[0],x,427,C.mint,300);txt(s,v[1],x,458,315,96,{size:'15pt',color:'#D5E7E0'});});
  txt(s,'Ce sont des hypothèses à valider, pas des résultats d’enquête.',68,594,1000,24,{size:'11pt',bold:true,color:C.coral});
  addNote(s,['Question d’entretien Client : racontez votre dernière réparation, du premier symptôme jusqu’au paiement.','Question Pro : quel temps perdez-vous avant et après chaque intervention?','Question gestionnaire : quelles informations vous manquent pour prévenir les pannes?']);
}

// 6 — Market evidence & sizing
{
  const s=bodySlide(p,'05 · Marché','Grand Tunis pour tester, la Tunisie pour grandir',6,false);
  const stats=[['2,88 M','habitants dans Tunis, Ariana, Ben Arous et Manouba (INS, 2024)'],['10,5 M','internautes en Tunisie (DataReportal, janvier 2025)'],['3 600','interventions payées visées en année 1 — hypothèse de scénario']];
  stats.forEach((v,i)=>{const x=68+i*384;txt(s,v[0],x,196,330,66,{size:'32pt',bold:true,color:i===2?C.coral:C.teal});txt(s,v[1],x,269,330,72,{size:'14pt',color:C.text});});
  line(s,68,365,1140,C.line,1);
  label(s,'CALCULER LE MARCHÉ DE BAS EN HAUT',68,391,C.teal,620);
  txt(s,'Logements ciblés × interventions annuelles par logement × panier moyen',68,428,620,54,{size:'19pt',bold:true,color:C.ink});
  txt(s,'SAM = foyers accessibles dans les zones de lancement; SOM = interventions réellement servies selon le nombre de pros actifs et les créneaux disponibles.',68,499,610,88,{size:'14pt',color:C.text});
  shape(s,736,389,1,196,C.line);
  label(s,'DONNÉES À RECUEILLIR',780,391,C.coral,400);
  txt(s,'• fréquence annuelle des pannes\n• budget et panier par métier\n• part des clients qui rappellent le même pro\n• logements gérés par les partenaires B2B',780,430,410,122,{size:'14pt',color:C.text});
  txt(s,'La population connectée signale une possibilité de distribution; elle ne prouve pas la demande payante.',68,613,1135,25,{size:'10pt',bold:true,color:C.muted});
  addNote(s,['INS, population au 1er juillet 2024 : Tunis 1 075 950; Ariana 666 520; Ben Arous 721 601; Manouba 417 935. Somme = 2 882 006. Source : https://www.ins.tn/statistiques/111','DataReportal, Digital 2025 Tunisia : 10,5 millions d’internautes en janvier 2025. Indicateur général, non spécifique à l’achat de services à domicile. Source : https://datareportal.com/reports/digital-2025-tunisia','Le volume d’interventions année 1 est une hypothèse commerciale à valider.']);
}

// 7 — Market study plan / competition
{
  const s=bodySlide(p,'06 · Étude de marché','Une étude courte, centrée sur le comportement réel',7,false);
  table(s,[
    ['Volet','Méthode et échantillon','Décision à éclairer'],
    ['Clients','100 ménages; 20 entretiens; 3 zones Grand Tunis','Confiance, budget, urgence, réachat'],
    ['Professionnels','50 artisans; 15 entretiens approfondis','Commission acceptable, capacité, outils'],
    ['B2B','10 syndics / résidences / assurances','Contrat pilote, délais et niveau de service'],
    ['Concurrence','Audit de 30 parcours : bouche-à-oreille, groupes, annonces, plateformes','Prix, délai, preuves, garanties, couverture'],
    ['Test produit','Prototype concierge; 8 semaines; demandes suivies manuellement','Conversion, satisfaction, rétention, qualité'],
  ],68,184,1140,355,{headerFill:C.ink2,fill:C.paper,altFill:'#EEF2ED'});
  txt(s,'Échantillons proposés : ils constituent un protocole, pas une enquête déjà réalisée.',68,568,1120,27,{size:'11pt',bold:true,color:C.coral});
  txt(s,'Seuils de passage : ≥ 30 % des clients interrogés veulent un rappel d’entretien; ≥ 60 % des pros pilotes acceptent l’offre; ≥ 4,5/5 de satisfaction sur 50 interventions.',68,607,1125,39,{size:'12pt',bold:true,color:C.ink});
  addNote(s,['Prévoir consentement, anonymisation et séparation des coordonnées des réponses.','Comparer les alternatives réellement utilisées dans chaque zone; ne pas choisir les concurrents avant l’audit.']);
}

// 8 — Marketing mix
{
  const s=bodySlide(p,'07 · Marketing mix','Les 4P : une promesse mesurable',8,true);
  const data=[
    ['PRODUIT','Passeport maison, diagnostic guidé, devis comparables, pro vérifié, historique et rappels.','Commencer par 3 métiers récurrents : plomberie, électricité, climatisation.'],
    ['PRIX','Client : recherche gratuite; frais de service transparents. Pro : commission par mission, puis outils premium.','Tester la commission de 10 % déjà présente dans le code et le frais 2,5 TND; confirmer l’acceptabilité.'],
    ['DISTRIBUTION','Application mobile/web; acquisition locale; prescripteurs syndics, assurances et magasins de pièces.','Lancer dans 3 zones denses du Grand Tunis, puis étendre selon la liquidité locale.'],
    ['PROMOTION','Contenus d’entretien saisonnier, parrainage après intervention et preuves de qualité vérifiées.','Mesurer CAC, conversion devis→mission et réachat avant d’augmenter les dépenses médias.'],
  ];
  data.forEach((v,i)=>{const y=190+i*112;txt(s,v[0],68,y,190,28,{size:'13pt',bold:true,color:i===1?C.coral:C.mint});txt(s,v[1],272,y-2,490,66,{size:'14pt',color:C.paper});txt(s,v[2],785,y-2,425,72,{size:'12pt',color:'#BCD2CB'});if(i<3)line(s,68,y+88,1140,'#35605A',1);});
  txt(s,'Les taux et prix sont des hypothèses à tester; aucune grille commerciale n’est encore validée.',68,638,1135,23,{size:'10pt',bold:true,color:C.coral});
  addNote(s,['Le backend actuel contient des paramètres de commission par défaut à 10 % et un frais de 2,5 TND dans le parcours sandbox. Les conserver ici comme base d’expérimentation, pas comme tarif final.']);
}

// 9 — SWOT
{
  const s=bodySlide(p,'08 · Diagnostic','SWOT DAR PLUS',9,false);
  const quadrants=[
    ['FORCES',C.teal,['Application déjà amorcée et comptes Client/Pro/Admin','Réservations Firestore et logique métier réutilisables','Connaissance du terrain et approche bilingue']],
    ['FAIBLESSES',C.coral,['Fonctions Pro, agenda, chat et paiements réels inachevés','Données de démonstration et qualité opérationnelle à fiabiliser','Marque, preuve de demande et modèle de prix à valider']],
    ['OPPORTUNITÉS',C.teal,['Passeport d’entretien et récurrence au-delà de l’urgence','Partenariats B2B avec syndics, résidences et assureurs','Numérisation des artisans et suivi des garanties']],
    ['MENACES',C.coral,['Désintermédiation après la première rencontre','Qualité de service inégale et litiges de prix','Coût d’acquisition, fraude, protection des données et liquidité locale']],
  ];
  quadrants.forEach((q,i)=>{const x=68+(i%2)*580, y=183+Math.floor(i/2)*220;label(s,q[0],x,y,q[1],500);line(s,x,y+27,520,q[1],2);q[2].forEach((v,j)=>txt(s,'• '+v,x,y+47+j*42,530,38,{size:'13pt',color:C.text}));});
  txt(s,'Le risque central est l’exécution locale : qualité, disponibilité et confiance doivent croître ensemble.',68,625,1120,28,{size:'13pt',bold:true,color:C.ink});
  addNote(s,['SWOT déduite de la revue de code et des hypothèses de marché; à compléter après entretiens et audit concurrentiel.']);
}

// 10 — Business Model Canvas
{
  const s=bodySlide(p,'09 · Modèle économique','Business Model Canvas',10,false);
  const vals=[
    ['PARTENAIRES CLÉS\nArtisans, syndics, assureurs, magasins de pièces, incubateurs.','ACTIVITÉS CLÉS\nVérifier les pros; gérer matching, support, qualité et rappels.','PROPOSITION DE VALEUR\nLe passeport maison transforme une réparation isolée en entretien traçable et anticipé.','RELATION CLIENT\nAccompagnement à la première demande; suivi, garanties et rappels utiles.','SEGMENTS CLIENTS\nMénages; propriétaires bailleurs; résidences et gestionnaires.'],
    ['', 'RESSOURCES CLÉS\nApplication, données consenties, réseau Pro, équipe produit et opérations.','','CANAUX\nApplication; web; référencement local; recommandations; partenariats B2B.',''],
    ['STRUCTURE DE COÛTS\nÉquipe produit/ops, cloud & sécurité, acquisition, support et contrôle qualité.','','REVENUS\nCommission mission, frais de service, abonnement Pro et contrats B2B.','',''],
  ];
  const t=table(s,vals,68,184,1140,426,{headerFill:C.ink2,fill:'#F8FAF7',altFill:'#EAF1EC'});
  t.merge({startRow:0,endRow:1,startColumn:0,endColumn:0});
  t.merge({startRow:0,endRow:1,startColumn:2,endColumn:2});
  t.merge({startRow:0,endRow:1,startColumn:4,endColumn:4});
  t.merge({startRow:2,endRow:2,startColumn:0,endColumn:1});
  t.merge({startRow:2,endRow:2,startColumn:2,endColumn:4});
  txt(s,'Modèle hybride : transaction pour démarrer, revenu récurrent lorsque l’usage et la valeur sont démontrés.',68,627,1135,28,{size:'12pt',bold:true,color:C.teal2});
  addNote(s,['Chaque bloc décrit une hypothèse de modèle. Les abonnements et contrats B2B sont des pistes à valider et ne sont pas présentés comme disponibles dans l’application actuelle.']);
}

// 11 — Implementation / pre-start
{
  const s=bodySlide(p,'10 · Mise en œuvre','De la validation au lancement en 12 mois',11,true);
  const stages=[
    ['0–6 SEM.','VALIDER','Entretiens, audit concurrence, prix testés, zones et métiers prioritaires.'],
    ['M2–M4','FIABILISER','Règles Firestore, profils Pro, offres, calendrier, devis et support.'],
    ['M5–M7','PILOTER','Passeport v1, rappels, 100 pros, 500 ménages, contrôle qualité manuel.'],
    ['M8–M12','LANCER','Paiement sécurisé, mesure CAC/rétention, 3 zones, décision d’expansion.'],
  ];
  line(s,92,295,1060,'#35605A',3);
  stages.forEach((v,i)=>{const x=68+i*290;shape(s,x+12,283,24,24,i===0?C.coral:C.mint,12);txt(s,v[0],x,217,260,24,{size:'11pt',bold:true,color:C.mint});label(s,v[1],x,333,C.paper,260);txt(s,v[2],x,365,244,112,{size:'14pt',color:'#D5E7E0'});});
  line(s,68,513,1140,'#35605A',1);
  label(s,'AVANT LA CRÉATION JURIDIQUE',68,542,C.coral,450);
  txt(s,'Accord fondatrices · propriété du code et de la marque · statut et fiscalité · politique de confidentialité · contrats Pro/clients · assurance responsabilité · budget de lancement.',68,576,1090,62,{size:'14pt',color:C.paper});
  addNote(s,['Le calendrier est indicatif et suppose une équipe fondatrice engagée et un financement de pré-amorçage disponible.','Vérifier les formalités avec un expert comptable/juriste en Tunisie et demander le pré-label/label Startup Act si les critères sont réunis.']);
}

// 12 — Operating / revenue model
{
  const s=bodySlide(p,'11 · Business model','Des revenus alignés sur la valeur créée',12,false);
  table(s,[
    ['Moteur','Qui paie ?','Quand ?','Règle de base pour le scénario'],
    ['Commission mission','Professionnel / transaction','Mission terminée et payée','10 % du montant prestation (hypothèse actuelle)'],
    ['Frais de service','Client','Au paiement','2,5 TND / commande (sandbox existant; à tester)'],
    ['Pro Plus','Professionnel','Mensuel, après valeur démontrée','25–35 TND / mois selon année et fonctions'],
    ['Passeport & entretien','Ménage','Mensuel ou annuel','8–12 TND / mois; rappels, carnet et garantie'],
    ['Contrats B2B','Syndic / résidence / assurance','Contrat annuel','5–10 k TND / an selon logements et SLA'],
  ],68,185,1140,360,{headerFill:C.ink2,fill:C.paper,altFill:'#EEF2ED'});
  txt(s,'À garder gratuit : inscription, diagnostic initial et comparaison transparente. Facturer le gain de temps, la traçabilité et la qualité vérifiée.',68,570,1110,58,{size:'15pt',bold:true,color:C.ink});
  addNote(s,['Tous les montants autres que les paramètres déjà présents dans le code sont des hypothèses de prix.','Tester trois niveaux de prix avec des vrais clients et professionnels avant d’implémenter les abonnements.']);
}

// 13 — Financing
{
  const s=bodySlide(p,'12 · Financement initial','180 000 TND pour finir le produit et lancer le pilote',13,true);
  const uses=[['Emplois','TND'],['Produit, sécurité, paiement et passeport v1','55 000'],['Acquisition et étude terrain','35 000'],['Équipe fondatrice / opérations de lancement','45 000'],['Onboarding, support et contrôle qualité','25 000'],['Juridique, comptabilité, conformité','10 000'],['Fonds de roulement et imprévus','10 000'],['TOTAL EMPLOIS','180 000']];
  const sources=[['Ressources proposées','TND'],['Apports fondatrices','35 000'],['Incubation / aide / concours','45 000'],['Investisseur providentiel','100 000'],['TOTAL RESSOURCES','180 000']];
  table(s,uses,68,190,690,370,{headerFill:C.teal2,fill:'#143733',altFill:'#1A433E',text:C.paper,border:'#35605A'});
  table(s,sources,798,190,410,265,{headerFill:C.coral,fill:'#143733',altFill:'#1A433E',text:C.paper,border:'#35605A'});
  label(s,'MÉCANISMES À PRIVILÉGIER',798,491,C.mint,390);
  txt(s,'Apports fondatrices + aides non dilutives, puis angel après preuve pilote.\nDette seulement après revenus prévisibles.',798,525,408,68,{size:'12pt',color:C.paper});
  txt(s,'Scénario de financement, non accord acquis. Le label Startup Act et ses avantages dépendent d’une éligibilité et d’une décision officielles.',68,601,1125,44,{size:'10pt',color:'#BCD2CB'});
  addNote(s,['Enveloppe de financement à discuter, pas une demande adressée à un financeur.','Startup Tunisia décrit les avantages du cadre, notamment le compte spécial en devises, une exonération d’impôt sur les sociétés et une carte technologique portée à 100 k TND/an pour les startups; l’éligibilité, les modalités et l’actualité doivent être vérifiées avant d’intégrer ces avantages au plan. Source: https://startup.gov.tn/en/startup_act/benefits_to_Startups','Sources de fonds proposées : apport, accompagnement/incubation et investisseur providentiel. Ne pas budgéter une subvention comme acquise.']);
}

// 14 — Revenue forecast
{
  const s=bodySlide(p,'13 · Prévisions','Chiffre d’affaires : scénario central sur 3 ans',14,false);
  table(s,[
    ['Source de revenu (k TND)','Année 1','Année 2','Année 3'],
    ['Commissions sur missions','46,8','134,4','306,0'],
    ['Frais de service','9,0','24,0','51,0'],
    ['Abonnements professionnels','15,0','52,2','126,0'],
    ['Passeport / entretien ménages','14,4','54,0','180,0'],
    ['Contrats B2B','10,0','64,0','150,0'],
    ['Chiffre d’affaires total','95,2','328,6','813,0'],
  ],68,184,1140,336,{headerFill:C.ink2,fill:C.paper,altFill:'#EEF2ED'});
  txt(s,'Activité opérationnelle',68,550,270,23,{size:'11pt',bold:true,color:C.muted});
  txt(s,'3 600',68,581,150,47,{size:'25pt',bold:true,color:C.teal});txt(s,'missions payées en A1',68,629,230,22,{size:'10pt',color:C.muted});
  txt(s,'9 600',416,581,150,47,{size:'25pt',bold:true,color:C.teal});txt(s,'missions payées en A2',416,629,230,22,{size:'10pt',color:C.muted});
  txt(s,'20 400',764,581,180,47,{size:'25pt',bold:true,color:C.coral});txt(s,'missions payées en A3',764,629,240,22,{size:'10pt',color:C.muted});
  txt(s,'Hypothèses : panier moyen 130 / 140 / 150 TND; commission 10 %; frais 2,5 TND; abonnements et B2B en montée progressive.',68,660,1140,18,{size:'8pt',color:C.muted});
  addNote(s,['Toutes les valeurs sont des prévisions hypothétiques, en milliers de TND, pas un historique de ventes.','Calculs missions : année 1 3 600 × 130 TND; année 2 9 600 × 140; année 3 20 400 × 150. Commission = 10 % du GMV; frais client = 2,5 TND/commande.','Abonnement Pro : 50 × 25 × 12 = 15 k; 150 × 29 × 12 = 52,2 k; 300 × 35 × 12 = 126 k.','Plans ménage : 100 × 12 × 12 = 14,4 k; 500 × 9 × 12 = 54 k; 1 500 × 10 × 12 = 180 k.','Contrats B2B : 2 × 5 k; 8 × 8 k; 15 × 10 k. Ce rythme dépendra du pilote et de la rétention.']);
}

// 15 — P&L
{
  const s=bodySlide(p,'14 · Compte de résultat','Le scénario atteint l’équilibre opérationnel en année 2',15,false);
  table(s,[
    ['k TND','Année 1','Année 2','Année 3'],
    ['Chiffre d’affaires','95,2','328,6','813,0'],
    ['Charges d’exploitation','(216,0)','(305,0)','(478,0)'],
    ['EBE / EBITDA','(120,8)','23,6','335,0'],
    ['Amortissements','(12,0)','(18,0)','(25,0)'],
    ['Résultat d’exploitation','(132,8)','5,6','310,0'],
    ['Charges financières','(3,0)','(4,0)','(3,0)'],
    ['Résultat avant impôt','(135,8)','1,6','307,0'],
  ],68,184,770,375,{headerFill:C.ink2,fill:C.paper,altFill:'#EEF2ED'});
  label(s,'LECTURE DU SCÉNARIO',880,202,C.teal,300);
  txt(s,'A1',880,244,68,36,{size:'20pt',bold:true,color:C.coral});txt(s,'Investir dans la qualité et l’offre locale; perte planifiée.',950,245,258,54,{size:'13pt',color:C.text});
  txt(s,'A2',880,335,68,36,{size:'20pt',bold:true,color:C.teal});txt(s,'EBE positif; marge mince, sensible au volume et au CAC.',950,336,258,54,{size:'13pt',color:C.text});
  txt(s,'A3',880,426,68,36,{size:'20pt',bold:true,color:C.teal});txt(s,'Expansion après preuve de rétention et de qualité.',950,427,258,54,{size:'13pt',color:C.text});
  line(s,880,512,328,C.line,1);
  txt(s,'Résultat avant impôt, sans impôt calculé ni nouvelle levée. Faire valider le régime fiscal et les amortissements par un expert-comptable tunisien.',880,531,328,95,{size:'10pt',color:C.muted});
  txt(s,'Hypothèses de charges annuelles : salaires/freelances 108 / 160 / 240 k; tech 24 / 36 / 50 k; marketing 36 / 48 / 70 k; opérations 30 / 43 / 88 k; administration & juridique 18 / 18 / 30 k.',68,590,770,72,{size:'9pt',color:C.muted});
  addNote(s,['Montants en milliers de dinars tunisiens. Compte simplifié avant impôt, établi à partir des hypothèses de chiffre d’affaires et de charges présentées.','EBE : CA moins charges d’exploitation. Résultat d’exploitation : EBE moins amortissements. Résultat avant impôt : résultat d’exploitation moins charges financières.','Année 2 : 328,6 − 305 = 23,6 d’EBE; moins 18 d’amortissements et 4 de charges financières = 1,6.','Année 3 : 813 − 478 = 335; −25 −3 =307. La fiscalité dépendra du statut et de l’éligibilité effective au Startup Act.']);
}

// 16 — Business plan and KPIs
{
  const s=bodySlide(p,'15 · Plan d’affaires','Les décisions de croissance sont liées à des seuils',16,true);
  table(s,[
    ['Étape','Objectif opérationnel','Indicateur de passage'],
    ['Valider','Douleur, fréquence, confiance et prix','≥ 100 clients et 50 pros interrogés'],
    ['Piloter','3 métiers, 3 zones, qualité suivie manuellement','50 missions; note ≥ 4,5/5; litiges < 3 %'],
    ['Répéter','Rappels, disponibilité, offres Pro et paiement fiable','Réachat 90 j ≥ 20 %; CAC récupéré < 6 mois'],
    ['Étendre','B2B, nouvelles zones et automatisation','Marge contribution positive par zone'],
  ],68,185,1140,294,{headerFill:C.teal2,fill:'#143733',altFill:'#1A433E',text:C.paper,border:'#35605A'});
  label(s,'ÉQUIPE ET GOUVERNANCE',68,511,C.mint,390);
  txt(s,'Sirine : produit et espace professionnel · Yasmine : parcours client et acquisition · renforts : opérations qualité, support, finance/juridique.',68,545,700,66,{size:'14pt',color:C.paper});
  label(s,'RISQUES À PILOTER',830,511,C.coral,300);
  txt(s,'Liquidité locale · fraude / litiges · sécurité des données · dérive CAC · pannes sans créneau disponible.',830,545,370,70,{size:'13pt',color:'#D5E7E0'});
  addNote(s,['Plan d’affaires synthétique. Les objectifs sont des garde-fous proposés pour décider si on continue, ajuste ou arrête une zone.','Responsabilités Sirine/Yasmine alignées sur le rapport d’avancement; confirmer la répartition entre fondatrices avant incorporation.']);
}

// 17 — Recommendation / close
{
  const s=p.slides.add();s.background.fill=C.ink;
  txt(s,'LA PREMIÈRE ÉTAPE',68,55,900,25,{size:'11pt',bold:true,color:C.mint});
  txt(s,'Prouver que la maison\nveut être suivie.',68,132,920,150,{size:'44pt',bold:true,color:C.paper});
  line(s,68,315,78,C.coral,4);
  txt(s,'Lancer un pilote de 8 semaines dans le Grand Tunis avant d’engager l’expansion ou une levée importante.',68,350,820,80,{size:'22pt',color:'#D5E7E0'});
  txt(s,'À obtenir au pilote',68,498,260,25,{size:'13pt',bold:true,color:C.mint});
  txt(s,'50 missions suivies  ·  4,5/5 de satisfaction  ·  20 % de réachat à 90 jours  ·  60 % de pros prêts à continuer',68,540,1060,56,{size:'17pt',bold:true,color:C.paper});
  txt(s,'Données de marché : INS · DataReportal 2025  |  Cadre startup : Startup Tunisia  |  Projections : hypothèses de travail',68,652,1110,22,{size:'9pt',color:'#A7C5BC'});
  footer(s,17,true);
  addNote(s,['Appel à l’action : financer et réaliser le pilote, puis décider sur données observées.','Sources : INS https://www.ins.tn/statistiques/111 ; DataReportal https://datareportal.com/reports/digital-2025-tunisia ; Startup Tunisia https://startup.gov.tn/en/startup_act/benefits_to_Startups']);
}

await fs.mkdir(BUILD,{recursive:true}); await fs.mkdir(OUT,{recursive:true});
for(let i=0;i<p.slides.items.length;i++){
  const b=await p.export({slide:p.slides.items[i],format:'png',scale:1});
  await fs.writeFile(path.join(BUILD,`slide-${String(i+1).padStart(2,'0')}.png`),new Uint8Array(await b.arrayBuffer()));
}
const montage=await p.export({format:'webp',montage:true});
await fs.writeFile(path.join(BUILD,'deck-montage.webp'),new Uint8Array(await montage.arrayBuffer()));
const pptx=await PresentationFile.exportPptx(p);
await pptx.save(path.join(BUILD,'draft.pptx'));
console.log(JSON.stringify({slides:p.slides.items.length,draft:path.join(BUILD,'draft.pptx'),previewDirectory:BUILD,final:FINAL}));
