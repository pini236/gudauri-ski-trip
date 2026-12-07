/* /app, the short link to the app (round 28, decision 75; round 37; promo launch stage 1, 6.12.2026). Android goes
   straight on to Google Play, an iPhone or iPad to the App Store, and a computer stays and is shown both badges.
   /app?s=<group> names where the share came from (lowercase [a-z0-9_-], max 40, default share): it is the Play
   utm_source (utm_medium=app_link, utm_campaign=launch-2026) and the Apple ct. A link names a group, never a person.
   Measurement (docs/GROWTH.md: app_link_view, app_download): ONE sendBeacon per view straight to the EU PostHog
   endpoint, no library, no stored id, so the redirect never waits. Nothing is sent when the analytics switch is off,
   in an internal browser, when the page is hidden (a link preview) or for crawlers. Without scripts the page still
   shows the official badge and the site link. */
(function(){
  var PLAY='https://play.google.com/store/apps/details?id=io.github.pini236.skiapp';
  var APPLE='https://apps.apple.com/app/gudi-gudauri-ski-map/id6825506333';
  var PT=''; // App Store Connect provider token (Analytics, Campaigns); empty until Pini sends it: then pt is left out
  var KEY='phc_njMEqbLpeiRxvqRxpop9m8pP4xwb6PHnqjuvaTxu9Ch3'; // the site's public PostHog key (js/telemetry.js)
  var src='share';
  try{src=(new URLSearchParams(location.search).get('s')||'').toLowerCase().replace(/[^a-z0-9_-]/g,'').slice(0,40)||'share';}catch(e){}
  var url=PLAY+'&referrer='+encodeURIComponent('utm_source='+src+'&utm_medium=app_link&utm_campaign=launch-2026');
  var apple=APPLE+'?'+(PT?'pt='+encodeURIComponent(PT)+'&':'')+'ct='+encodeURIComponent(src)+'&mt=8';
  var ua=navigator.userAgent||'';
  var ios=/iPhone|iPad|iPod/.test(ua)||(navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1);
  var android=/Android/.test(ua);
  function $(id){return document.getElementById(id);}
  var lang=document.documentElement.lang;
  $('alBadge').href=url;
  $('alBadgeIos').href=apple;
  if(['he','en','ru','ka'].indexOf(lang)>=0)$('alBadgeImg').src='img/badges/play-'+lang+'.png';
  // i18n.js names the page after the site in the other languages; this page keeps the store name
  if(window.I18N)I18N.ready.then(function(){if(lang!=='he')document.title=T('applink.title');});

  // measurement: the same kill switch and internal flag as js/telemetry.js, read here without loading it
  function allowed(){
    try{
      var live=!/^(localhost|127\.)/.test(location.hostname)&&!navigator.webdriver&&!/headless/i.test(ua);
      if(!live&&!window.GUD_APPLINK_TEST)return false; // tests set the flag
      if(document.visibilityState&&document.visibilityState!=='visible')return false;
      if(/bot|crawl|spider|slurp|preview|facebookexternalhit|WhatsApp\/|TelegramBot|Twitterbot|skype|curl|headless/i.test(ua))return false;
      if((JSON.parse(localStorage.getItem('gud-prefs')||'{}')).analytics===false)return false;
      if(localStorage.getItem('gud-internal')==='1')return false;
    }catch(e){}
    return true;
  }
  var VID='al-'+Math.random().toString(36).slice(2)+Date.now().toString(36); // one id per view, never stored
  function ev(name,props){
    if(window.GUD_APPLINK_TEST)props.is_internal=true; // test traffic stays out of the dashboards
    props.$process_person_profile=false;props.$lib='web';props.platform='web';props.install_channel='web';
    return {event:name,distinct_id:VID,properties:props,timestamp:new Date().toISOString()};
  }
  function send(list){
    try{if(!allowed()||!navigator.sendBeacon)return;
      navigator.sendBeacon('https://eu.i.posthog.com/batch/',new Blob([JSON.stringify({api_key:KEY,batch:list})],{type:'text/plain'}));}catch(e){}
  }
  var guess=ios?'ios':android?'android':'desktop';
  var list=[ev('app_link_view',{link_source:src,platform_guess:guess,lang:lang})];
  if(ios||android)list.push(ev('app_download',{store:ios?'appstore':'play',link_source:src,trigger:'redirect'}));
  send(list);
  [['alBadge','play'],['alBadgeIos','appstore']].forEach(function(b){
    $(b[0]).addEventListener('click',function(){send([ev('app_download',{store:b[1],link_source:src,trigger:'badge'})]);});
  });

  // a phone goes straight to its own store; a computer stays and shows both badges (no automatic jump)
  if(ios||android){
    $(ios?'alBadge':'alBadgeIos').hidden=true;
    $('alSite').hidden=true;
    $('alGoing').hidden=false;
    $(ios?'alGoingPlay':'alGoingIos').hidden=true;
    location.replace(ios?apple:url);
  }
})();
