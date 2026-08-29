const IS_DISABILITY_SEAT=false;
const PREFER_LOWER_SEATS=false;

let ST=true,tried=new Set(),lastClickedSeat=null,reloadT=null,lastActivity=Date.now();
let seatClicks=0,availableSeats=[],seatIndex=0;
let alertAudio=null;

const TOAST_TEXT="unavailable";
let handlingError=false;

function onSeatUnavailable(){
 if(handlingError)return;
 handlingError=true;

 seatClicks=0;
 seatIndex=0;
 availableSeats=[];

 setTimeout(()=>{
  handlingError=false;
  scanSeats();
 },300);
}

function playSound(){
 if(alertAudio)return;
 alertAudio=new Audio("https://github.com/unknownlakuser/publicjs/raw/main/Happy%20Bell.wav");
 alertAudio.loop=true;
 const start=()=>alertAudio.play().catch(()=>{});
 start();
 document.addEventListener("click",start,{once:true});
}

function checkBookingIdParam(){
 const params=new URLSearchParams(window.location.search);
 if(params.has("bookingId")){
  playSound();
 }
}

function reloadAfterDelay(){
 if(handlingError)return;

 handlingError=true;

 const delay=RD(3000,5000);

 setTimeout(()=>{
  location.reload();
 },delay);
}

const observer=new MutationObserver(muts=>{
 for(const m of muts){
  for(const n of m.addedNodes){

   if(n.nodeType!==1)continue;

   const text=(n.innerText||"").toLowerCase();

   if(text.includes(TOAST_TEXT)){
    onSeatUnavailable();
    return;
   }

   if(
    text.includes("seat selection incomplete") ||
    text.includes("please select seats for all passengers")
   ){
    reloadAfterDelay();
    return;
   }
  }
 }
});

const toaster=document.getElementById("_rht_toaster")||document.body;
observer.observe(toaster,{childList:true,subtree:true});

const FB=document.createElement("button");
FB.textContent="Pause";
FB.style.cssText="position:fixed;top:20px;left:20px;z-index:9999;padding:18px 25px;background:#e42f40;color:#fff;border:none;border-radius:6px;cursor:pointer;font-size:18px;box-shadow:0 2px 6px rgba(0,0,0,.3)";
document.body.appendChild(FB);

function updateButton(){
 FB.textContent=ST?"Pause":"Start";
 FB.style.background=ST?"#e42f40":"#1bd158";
}

FB.onclick=()=>{
 ST=!ST;
 updateButton();

 if(ST){
  waitForSeats();
  detectPassengerPage();
 }
};

updateButton();

const RD=(a,b)=>Math.floor(Math.random()*(b-a+1))+a;
const NL=t=>t.replace(/\s+/g," ").trim();

const kick=()=>lastActivity=Date.now();

function SN(s){
 return Number(s.label.match(/\d+/)?.[0]||0);
}

function isLowerSeat(label){
 const t=NL(label).toUpperCase();
 return /\bLL\b|\bRL\b|\bL\b/.test(t);
}

function RD_FAST(minFast,maxFast,minNormal,maxNormal){
 return SEAT_COUNT>=3
  ? Math.floor(Math.random()*(maxFast-minFast+1))+minFast
  : Math.floor(Math.random()*(maxNormal-minNormal+1))+minNormal;
}

function onPay(){
 const el=document.querySelector('img[src*="ic_baseline-whatsapp"]');

 if(el){
  ST=false;
  updateButton();
  return true;
 }

 return false;
}

function SSAS(){
 const shipQuery=SHIP.toLowerCase().trim(),
       seatQuery=SEAT.toLowerCase().trim();

 let attempts=0;

 const trySelect=()=>{
  try{
   const cards=[...document.querySelectorAll("div.border.bg-white")]
    .filter(card =>
     card.textContent.toLowerCase().includes(shipQuery)
    );

   if(!cards.length)throw"no cards";

   for(const card of cards){

    const shipEl=card.querySelector(".text-sm.text-gray-600 .font-semibold");

    if(!shipEl)continue;

    if(!shipEl.textContent.toLowerCase().includes(shipQuery))continue;

    const seatCards=card.querySelectorAll("a.rounded-xl.border");

    for(const seatCard of seatCards){

     const seatEl=seatCard.querySelector(".font-semibold");

     if(
      seatEl &&
      seatEl.textContent.toLowerCase().includes(seatQuery)
     ){
      seatCard.click();
      return;
     }
    }
   }

   if(++attempts<300)setTimeout(trySelect,250);

  }catch{
   if(++attempts<300)setTimeout(trySelect,250);
  }
 };

 setTimeout(trySelect,250);
}

function passengerSleep(ms){
 return new Promise(resolve=>{
  setTimeout(resolve,ms);
 });
}

function isPassengerVisible(el){
 const style=window.getComputedStyle(el);
 const rect=el.getBoundingClientRect();

 return(
  style.display!=="none" &&
  style.visibility!=="hidden" &&
  style.opacity!=="0" &&
  rect.width>0 &&
  rect.height>0
 );
}

function getVisiblePassengers(){
 return Array.from(
  document.querySelectorAll('button[role="checkbox"]')
 ).filter(isPassengerVisible);
}

async function interactWithPassenger(checkbox){

 checkbox.scrollIntoView({
  behavior:"smooth",
  block:"center"
 });

 await passengerSleep(300);

 checkbox.focus();

 await passengerSleep(50);

 if(checkbox.getAttribute("aria-checked")!=="true"){
  checkbox.click();
 }

 await passengerSleep(300);
}

async function selectPassengers(){

 const passengersToSelect=reqseat
  .split(",")
  .map(function(x){
   return parseInt(x.trim(),10);
  })
  .filter(function(x){
   return !isNaN(x)&&x>0;
  });

 let checkboxes=getVisiblePassengers();

 for(let i=0;i<passengersToSelect.length;i++){

  const personNumber=passengersToSelect[i];
  const checkbox=checkboxes[personNumber-1];

  if(!checkbox)continue;

  await interactWithPassenger(checkbox);
 }

 await passengerSleep(500);

 checkboxes=getVisiblePassengers();

 const allSelected=passengersToSelect.every(function(personNumber){

  const checkbox=checkboxes[personNumber-1];

  return(
   checkbox &&
   checkbox.getAttribute("aria-checked")==="true"
  );
 });

 if(!allSelected)return;

 const proceedButton=Array.from(
  document.querySelectorAll('button[type="submit"]')
 ).find(function(button){

  return(
   isPassengerVisible(button) &&
   button.textContent.trim().toUpperCase()==="PROCEED"
  );
 });

 if(!proceedButton)return;

 proceedButton.scrollIntoView({
  behavior:"smooth",
  block:"center"
 });

 await passengerSleep(300);

 proceedButton.focus();

 await passengerSleep(200);

 proceedButton.click();
}

function detectPassengerPage(){

 if(document.querySelector('button[role="checkbox"]')){
  selectPassengers();
  return;
 }

 setTimeout(detectPassengerPage,250);
}

function seatElements(){

 return[...document.querySelectorAll("svg g")].map(g=>{

  const r=g.querySelector("rect");

  if(!r)return null;

  const id=`${r.x.baseVal.value}-${r.y.baseVal.value}`;

  return{
   g,
   id,
   label:NL(g.querySelector("text")?.textContent||""),
   fill:(r.getAttribute("fill")||"").toLowerCase(),
   pwd:!!g.querySelector('image[href*="disability"]')
  };

 }).filter(Boolean);
}

function getSeatMapContainer(){

 return[...document.querySelectorAll("div")].find(el=>{

  const style=window.getComputedStyle(el);

  return(
   el.scrollHeight>el.clientHeight &&
   style.overflowY==="auto" &&
   el.querySelector("svg g rect")
  );

 })||null;
}

function scrollSeatIntoView(seat){

 const container=getSeatMapContainer();

 if(container){

  const seatRect=seat.g.getBoundingClientRect();
  const containerRect=container.getBoundingClientRect();

  if(
   seatRect.top<containerRect.top ||
   seatRect.bottom>containerRect.bottom
  ){

   const offset=
    seatRect.top-
    containerRect.top-
    container.clientHeight/2+
    seatRect.height/2;

   container.scrollBy({
    top:offset,
    behavior:"smooth"
   });
  }

 }else{

  seat.g.scrollIntoView({
   behavior:"smooth",
   block:"center"
  });
 }
}

function isSeatSelected(seat){

 const rect=seat.g.querySelector("rect");

 if(!rect)return false;

 const fill=(rect.getAttribute("fill")||"").toLowerCase();

 return fill!=="#fff";
}

function waitForSeatState(seat,timeout=1500){

 const start=Date.now();

 return new Promise(resolve=>{

  function check(){

   if(isSeatSelected(seat)){
    resolve(true);
    return;
   }

   if(Date.now()-start>=timeout){
    resolve(false);
    return;
   }

   requestAnimationFrame(check);
  }

  check();
 });
}

function dispatchSeatClick(seat){

 const rect=seat.g.querySelector("rect");

 if(!rect)return false;

 try{

  rect.dispatchEvent(
   new PointerEvent("pointerdown",{
    bubbles:true,
    composed:true,
    pointerType:"mouse"
   })
  );

 }catch{}

 rect.dispatchEvent(
  new MouseEvent("mousedown",{
   bubbles:true,
   composed:true
  })
 );

 try{

  rect.dispatchEvent(
   new PointerEvent("pointerup",{
    bubbles:true,
    composed:true,
    pointerType:"mouse"
   })
  );

 }catch{}

 rect.dispatchEvent(
  new MouseEvent("mouseup",{
   bubbles:true,
   composed:true
  })
 );

 rect.dispatchEvent(
  new MouseEvent("click",{
   bubbles:true,
   composed:true
  })
 );

 return true;
}

function waitForSeats(){

 if(!ST||onPay())return;

 if(document.querySelector("svg g rect"))
  requestAnimationFrame(scanSeats);
 else
  setTimeout(waitForSeats,120);
}

function scanSeats(){

 if(!ST||onPay())return;

 kick();

 let seats=seatElements().filter(s=>{

  if(s.fill!=="#fff")return false;

  if(IS_DISABILITY_SEAT&&!s.pwd)return false;

  if(!IS_DISABILITY_SEAT&&s.pwd)return false;

  if(seatskip.some(x=>s.label.includes(x)))return false;

  return true;
 });

 seats=seats.filter(s=>!tried.has(s.id));

 if(!seats.length){
  smartReload();
  return;
 }

 const lower=seats.filter(s=>isLowerSeat(s.label));

 const pool=
  PREFER_LOWER_SEATS&&lower.length>=SEAT_COUNT
   ?lower
   :seats;

 const A=[],B=[];

 for(const s of pool){

  const n=SN(s);

  if(START_SEAT==null||n>=START_SEAT)
   A.push(s);
  else
   B.push(s);
 }

 A.sort((a,b)=>SN(a)-SN(b));
 B.sort((a,b)=>SN(b)-SN(a));

 availableSeats=[...A,...B];

 seatIndex=0;
 seatClicks=0;

 assignNextSeat();
}

function assignNextSeat(){

 if(!ST)return;

 if(seatClicks>=SEAT_COUNT){
  waitForConfirmSeats();
  return;
 }

 const seat=availableSeats[seatIndex];

 if(!seat){
  smartReload();
  return;
 }

 seatIndex++;

 selectSeat(seat);
}

async function selectSeat(seat){

 if(!ST)return;

 kick();

 tried.add(seat.id);
 lastClickedSeat=seat;

 scrollSeatIntoView(seat);

 await passengerSleep(350);

 if(!ST)return;

 try{
  seat.g.setAttribute("tabindex","-1");
  seat.g.focus();
 }catch{}

 const rect=seat.g.querySelector("rect");

 if(!rect){
  assignNextSeat();
  return;
 }

 if((rect.getAttribute("fill")||"").toLowerCase()!=="#fff"){
  assignNextSeat();
  return;
 }

 dispatchSeatClick(seat);

 const selected=await waitForSeatState(seat);

 if(!selected){
  setTimeout(assignNextSeat,150);
  return;
 }

 seatClicks++;

 if(seatClicks>=SEAT_COUNT){
  waitForConfirmSeats();
  return;
 }

 setTimeout(
  assignSeat,
  RD_FAST(70,130,180,280)
 );
}

function getSeatPopup(){

 return window.innerWidth<768
  ?document.querySelector('div[role="dialog"]')
  :document.querySelector('div.hidden.md\\:block');
}

function assignSeat(){

 const popup=getSeatPopup();

 if(!popup){
  setTimeout(
   assignSeat,
   RD_FAST(30,60,100,150)
  );
  return;
 }

 const nextPassenger=popup.querySelector(
  'input[type="checkbox"]:not(:disabled):not(:checked)'
 );

 if(!nextPassenger){
  setTimeout(assignNextSeat,120);
  return;
 }

 setTimeout(()=>{

  try{
   nextPassenger.scrollIntoView({
    behavior:"smooth",
    block:"center"
   });
  }catch{}

  try{
   nextPassenger.focus();
  }catch{}

  setTimeout(()=>{

   nextPassenger.click();

   if(seatClicks>=SEAT_COUNT){

    setTimeout(
     waitForConfirmSeats,
     500
    );

   }else{

    setTimeout(
     assignNextSeat,
     RD_FAST(50,100,180,260)
    );
   }

  },150);

 },RD_FAST(80,140,220,320));
}

function getConfirmSeatsButton(){

 return[...document.querySelectorAll("button")]
  .find(button=>{

   const text=NL(
    button.textContent||""
   ).toUpperCase();

   return(
    text==="CONFIRM SEATS" &&
    button.offsetParent!==null
   );
  })||null;
}

function waitForConfirmSeats(){

 if(!ST||onPay())return;

 const button=getConfirmSeatsButton();

 if(!button){

  setTimeout(
   waitForConfirmSeats,
   150
  );

  return;
 }

 if(button.disabled){

  setTimeout(
   waitForConfirmSeats,
   150
  );

  return;
 }

 button.scrollIntoView({
  behavior:"smooth",
  block:"center"
 });

 setTimeout(()=>{

  if(!ST)return;

  const currentButton=getConfirmSeatsButton();

  if(
   !currentButton||
   currentButton.disabled
  ){

   waitForConfirmSeats();
   return;
  }

  try{
   currentButton.focus();
  }catch{}
  setTimeout(()=>{
   if(!ST)return;
   const finalButton=getConfirmSeatsButton();
   if(
    finalButton &&
    !finalButton.disabled
   ){
    finalButton.click();
   }
  },200);
 },300);
}

function smartReload(){
 if(!ST||reloadT)return;
 reloadT=setTimeout(()=>{
  if(!ST)return;
  tried.clear();
  reloadT=null;
  location.reload();

 },RD(9500,13000));
}
setInterval(()=>{
 if(!ST||onPay())return;
 if(Date.now()-lastActivity>45000){
  location.reload();
 }
},4000);
SSAS();
waitForSeats();
detectPassengerPage();
checkBookingIdParam();
