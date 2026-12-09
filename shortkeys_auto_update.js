// ==UserScript==
// @name         Bee Mail — automatic updates
// @version      1.0.0
// @description  טוען את קיצור המייל העדכני מהמאגר של אורן בכל הפעלה
// @match        *://go-srv:92/YTBWA/*
// @grant        none
// ==/UserScript==
(async function () {
  'use strict';
  if (location.hostname !== 'go-srv' || location.port !== '92' || !/^\/YTBWA\//i.test(location.pathname)) {
    alert('פתח את פרטי המשימה בדאטה ואז הפעל את הקיצור.'); return;
  }
  if (window.__beeMailUpdating) return;
  const documents=[];
  function visit(w) { try { documents.push(w.document); for(let i=0;i<w.frames.length;i++)visit(w.frames[i]); } catch {} }
  visit(window);
  const oldButtons=documents.flatMap(d=>Array.from(d.querySelectorAll('[data-bee-mail]')));
  if(oldButtons.some(b=>b.disabled))return;
  window.__beeMailUpdating=true;
  try {
    const url='https://raw.githubusercontent.com/baroren74-creator/send-mail/main/brief_completion_script?t='+Date.now();
    const response=await fetch(url,{cache:'no-store',credentials:'omit',referrerPolicy:'no-referrer',signal:AbortSignal.timeout(15000)});
    if(!response.ok)throw Error('לא ניתן לטעון את עדכון הקיצור מהגיט. נסה שוב.');
    const code=await response.text();
    if(!code.includes('@name         Brief Completion Button (standalone)') || !/@version\s+\d+\.\d+\.\d+/.test(code))throw Error('קובץ הקיצור מהגיט אינו תקין.');
    const install=new Function(code+'\n//# sourceURL=bee-mail-current.js');
    oldButtons.forEach(b=>b.remove());
    install();
  } catch(error) { alert('קיצור המייל לא עודכן: '+error.message); }
  finally { window.__beeMailUpdating=false; }
})();
