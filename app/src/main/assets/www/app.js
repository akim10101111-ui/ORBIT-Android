const categoryNames={online:'Онлайн',design:'Дизайн',data:'Данные',local:'На месте',dev:'Разработка',text:'Тексты',other:'Другое'};
const categoryIcons={online:'spark',design:'palette',data:'database',local:'map',dev:'code',text:'file',other:'layers'};
const categoryTitle=value=>categoryNames[String(value||'other').toLowerCase()]||'Другое';
const iconSvg=name=>{
 const paths={
 spark:'<path d="m12 2 1.7 6.3L20 10l-6.3 1.7L12 18l-1.7-6.3L4 10l6.3-1.7z"/><path d="m19 14 .8 2.2L22 17l-2.2.8L19 20l-.8-2.2L16 17l2.2-.8z"/>',
 palette:'<path d="M12 3a9 9 0 1 0 0 18h1.2a2 2 0 0 0 1.5-3.3 1.6 1.6 0 0 1 1.2-2.7h1.2A4.9 4.9 0 0 0 22 10c0-3.9-4.5-7-10-7Z"/><circle cx="7.5" cy="10" r="1"/><circle cx="10" cy="6.8" r="1"/><circle cx="15" cy="7.3" r="1"/>',
 database:'<ellipse cx="12" cy="5" rx="8" ry="3"/><path d="M4 5v7c0 1.7 3.6 3 8 3s8-1.3 8-3V5M4 12v7c0 1.7 3.6 3 8 3s8-1.3 8-3v-7"/>',
 map:'<path d="m9 18-6 3V6l6-3 6 3 6-3v15l-6 3-6-3Z"/><path d="M9 3v15m6-12v15"/>',
 code:'<path d="m8 8-4 4 4 4m8-8 4 4-4 4m-2-10-4 12"/>',
 file:'<path d="M6 3h8l4 4v14H6z"/><path d="M14 3v5h5M9 13h6m-6 4h6"/>',
 layers:'<path d="m12 3 9 5-9 5-9-5 9-5Z"/><path d="m3 12 9 5 9-5M3 16l9 5 9-5"/>',
 clock:'<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
 flag:'<path d="M5 21V4m0 1c5-5 9 4 15 0v10c-6 4-10-5-15 0"/>'
 };
 return '<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false">'+(paths[name]||paths.layers)+'</svg>';
};
const $=s=>document.querySelector(s),$$=s=>[...document.querySelectorAll(s)];let remoteTasks=[],remoteProjects=[],remoteStats=null;
const allTasks=()=>remoteTasks;
const allProjects=()=>remoteProjects;
const mapTask=t=>({id:t.id,title:t.title,desc:t.description,price:Number(t.reward),time:t.estimatedMinutes?(t.estimatedMinutes+' мин'):'Без срока',cat:t.category,kind:categoryTitle(t.category),icon:categoryIcons[String(t.category||'other').toLowerCase()],remote:true});
const mapProject=p=>({id:p.id,title:p.title,desc:p.description,price:Number(p.budgetMax),budgetMin:Number(p.budgetMin),budgetMax:Number(p.budgetMax),cat:p.category,category:categoryTitle(p.category),tags:[],client:p.owner?.displayName||'Заказчик',time:p.deadline?new Date(p.deadline).toLocaleDateString('ru-RU'):'Без срока',responses:p._count?.proposals||0,remote:true});const money=n=>n.toLocaleString('ru-RU')+' ₽';function refreshProfile(){profile();wallet()}function toast(t){let x=$('#toast');x.textContent=t;x.classList.add('show');setTimeout(()=>x.classList.remove('show'),2200)}function go(p){$$('.page').forEach(x=>x.classList.toggle('active',x.id===p));$$('.nav').forEach(x=>x.classList.toggle('active',x.dataset.page===p));$$('.top-link[data-page]').forEach(x=>x.classList.toggle('active',x.dataset.page===p));window.scrollTo(0,0);if(p==='tasks')renderTasks();if(p==='freelance')renderProjects();if(p==='wallet')wallet();if(p==='profile')profile()}$$('.nav').forEach(b=>b.onclick=()=>go(b.dataset.page));$$('.top-link[data-page]').forEach(b=>b.onclick=()=>go(b.dataset.page));$$('[data-go]').forEach(b=>b.onclick=()=>go(b.dataset.go));$('#quickProfile').onclick=()=>go('profile');function taskHTML(t){
 const cat=categoryTitle(t.cat),ico=iconSvg(categoryIcons[String(t.cat||'other').toLowerCase()]||'layers');
 return '<article class="market-card task-card"><div class="market-card-head"><div class="card-category"><span class="card-icon">'+ico+'</span><span><small>МИНИ-ЗАДАНИЕ</small><b>'+escapeHtml(cat)+'</b></span></div><div class="card-price"><small>НАГРАДА</small><b>'+money(t.price)+'</b></div></div><h3>'+escapeHtml(t.title)+'</h3><p class="card-description">'+escapeHtml(t.desc)+'</p><div class="card-separator"></div><div class="market-card-foot"><div class="card-meta"><span>'+iconSvg('clock')+escapeHtml(t.time)+'</span><span>'+iconSvg('spark')+'Быстрый старт</span></div><div class="card-actions"><button class="card-apply" data-take="'+escapeHtml(t.id)+'">Откликнуться <span>↗</span></button><button class="card-report" data-report-type="TASK" data-report-id="'+escapeHtml(t.id)+'" aria-label="Пожаловаться">'+iconSvg('flag')+'</button></div></div></article>';
}
function projectHTML(p){
 const cat=p.category||categoryTitle(p.cat),initials=String(p.client||'З').trim().slice(0,1).toUpperCase();
 return '<article class="market-card project-card"><div class="market-card-head"><div class="card-category"><span class="client-avatar">'+escapeHtml(initials)+'</span><span><small>ФРИЛАНС-ПРОЕКТ</small><b>'+escapeHtml(cat)+'</b></span></div><div class="card-price"><small>БЮДЖЕТ ДО</small><b>'+money(p.price)+'</b></div></div><h3>'+escapeHtml(p.title)+'</h3><p class="card-description">'+escapeHtml(p.desc)+'</p><div class="project-owner"><span>Заказчик</span><b>'+escapeHtml(p.client)+'</b><i>·</i><span>'+escapeHtml(p.time)+'</span></div><div class="card-separator"></div><div class="market-card-foot"><div class="card-meta"><span>'+iconSvg('layers')+escapeHtml(cat)+'</span><span>'+iconSvg('spark')+Number(p.responses||0)+' откликов</span></div><div class="card-actions"><button class="card-apply" data-res="'+escapeHtml(p.id)+'">Предложить работу <span>↗</span></button><button class="card-report" data-report-type="PROJECT" data-report-id="'+escapeHtml(p.id)+'" aria-label="Пожаловаться">'+iconSvg('flag')+'</button></div></div></article>';
}
function renderHome(){const items=allTasks();$("#homeTasks").innerHTML=items.slice(0,3).map(taskHTML).join("")||'<div class="empty"><b>Пока нет открытых заданий</b>'+(TaskoraAPI.getBase()?"Новые задания появятся здесь после публикации.":"Подключи API, чтобы загружать настоящие задания.")+'</div>';$$("[data-take]").forEach(b=>b.onclick=()=>take(b.dataset.take));wireReportButtons();renderStats()}
let taskFilter='all';function renderTasks(){let a=allTasks().filter(t=>taskFilter==='all'||t.cat===taskFilter),sort=$('#sortTasks').value;if(sort==='price')a.sort((x,y)=>y.price-x.price);if(sort==='quick')a.sort((x,y)=>parseInt(x.time)-parseInt(y.time));$('#taskCount').textContent=a.length+' доступных заданий';$('#taskList').innerHTML=a.map(taskHTML).join('')||'<div class="empty">В этой категории пока нет заданий.</div>';$$('[data-take]').forEach(b=>b.onclick=()=>take(b.dataset.take));wireReportButtons()}$$('[data-filter]').forEach(b=>b.onclick=()=>{taskFilter=b.dataset.filter;$$('[data-filter]').forEach(x=>x.classList.toggle('active',x===b));renderTasks()});$('#sortTasks').onchange=renderTasks;function modal(h){$('#modal').innerHTML=h;$('#modalbg').classList.add('show');$$('[data-close]').forEach(b=>b.onclick=close)}function close(){$('#modalbg').classList.remove('show')}$('#modalbg').onclick=e=>{if(e.target.id==='modalbg')close()};function take(id){
 let t=allTasks().find(x=>String(x.id)===String(id));
 if(!t){toast('Задание больше недоступно');return}
 if(!TaskoraAPI.getToken()){toast('Войди в аккаунт, чтобы откликнуться');return}
 modal('<h3>Отклик на задание</h3><p><b>'+escapeHtml(t.title)+'</b><br>'+escapeHtml(t.desc)+'<br><br>Вознаграждение: <b>'+money(t.price)+'</b>. Заказчик увидит отклик в кабинете.<div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="confirm">Отправить отклик</button></div>');
 $('#confirm').onclick=async()=>{
  try{
   if(!t.remote)throw new Error('Задание недоступно');await TaskoraAPI.applyTask(id);toast('Отклик отправлен')
   
   close();
  }catch(err){toast(err.message)}
 };
}let pFilter='all';function renderProjects(){
 let a=allProjects().filter(p=>pFilter==='all'||p.cat===pFilter);
 $('#projectCount').textContent=a.length+' открытых проектов';
 $('#projectList').innerHTML=a.map(projectHTML).join('')||'<div class="empty"><b>Пока нет открытых проектов</b>'+(TaskoraAPI.getBase()?'Новые проекты появятся здесь после публикации.':'Подключи API, чтобы загружать настоящие проекты.')+'</div>'
 $$('[data-res]').forEach(b=>b.onclick=()=>respond(b.dataset.res));wireReportButtons();
}$$('[data-pfilter]').forEach(b=>b.onclick=()=>{pFilter=b.dataset.pfilter;$$('[data-pfilter]').forEach(x=>x.classList.toggle('active',x===b));renderProjects()});function respond(id){
 const p=allProjects().find(x=>String(x.id)===String(id));
 if(!p){toast('Проект больше недоступен');return}
 if(!TaskoraAPI.getToken()){toast('Войди в аккаунт, чтобы отправить предложение');return}
 modal('<h3>Отклик на проект</h3><p>'+escapeHtml(p.title)+' · бюджет '+money(p.price)+'</p><label>Твоё предложение, ₽</label><input id="proposalAmount" type="number" min="'+p.budgetMin+'" max="'+p.budgetMax+'" value="'+p.budgetMax+'"><label>Расскажи, как выполнишь задачу</label><textarea id="responseText" maxlength="4000" placeholder="Твой опыт и план работы..."></textarea><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="send">Отправить</button></div>');
 $('#send').onclick=async()=>{
  const message=$('#responseText').value.trim(),amount=Number($('#proposalAmount').value);
  if(!message){toast('Добавь сообщение');return}
  if(!Number.isFinite(amount)||amount<p.budgetMin||amount>p.budgetMax){toast('Сумма должна быть в пределах бюджета');return}
  try{await TaskoraAPI.propose(id,amount,message);close();toast('Предложение отправлено');await syncMarketplace()}
  catch(err){toast(err.message)}
 };
}
$('#publish').onclick=()=>{
 if(!TaskoraAPI.getToken()){toast('Сначала войди в аккаунт');return}
 modal('<h3>Разместить проект</h3><p>Отклики и выбор исполнителя обрабатываются сервером.</p><label>Название</label><input id="newTitle" maxlength="120" placeholder="Например, создать логотип"><label>Описание</label><textarea id="newDesc" maxlength="8000" placeholder="Что нужно сделать?"></textarea><label>Категория</label><select id="newCat"><option value="design">Дизайн</option><option value="dev">Разработка</option><option value="text">Тексты</option><option value="other">Другое</option></select><label>Бюджет, ₽</label><input id="newPrice" type="number" min="1" max="10000000" placeholder="5000"><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="create">Опубликовать</button></div>');
 $('#create').onclick=async()=>{
  const title=$('#newTitle').value.trim(),description=$('#newDesc').value.trim(),price=Number($('#newPrice').value);
  if(title.length<5||description.length<30||!Number.isFinite(price)||price<1){toast('Проверь название, описание и бюджет');return}
  try{await TaskoraAPI.createProject({title,description,category:$('#newCat').value,budgetMin:price,budgetMax:price});close();await syncMarketplace();toast('Проект опубликован на сервере')}
  catch(err){toast(err.message)}
 };
};
async function wallet(){
 if(!TaskoraAPI.getToken()){
  $('#balance').textContent='—';$('#week').textContent='—';$('#total').textContent='—';$('#walletConnectionState').textContent='● Требуется вход';
  $('#transactions').innerHTML='<div class="empty"><b>Кошелёк недоступен без входа</b>Войди в аккаунт, чтобы увидеть серверный баланс и операции.</div>';
  $('#wallet .note').textContent='Показываются только серверные данные. Пополнение и вывод подключаются через платёжного провайдера.';
  return;
 }
 try{
  const {wallet:w,earnedTotal=0}=await TaskoraAPI.getWallet();
  if(!w)throw new Error('Кошелёк не найден');
  $('#balance').textContent=money(Number(w.balance));
  $('#week').textContent=money(Number(w.heldBalance));
  $('#total').textContent=money(Number(earnedTotal));$('#walletCurrency').textContent=w.currency||'RUB';
  $('#walletConnectionState').textContent='● Данные сервера';
  $('#transactions').innerHTML=w.entries?.length?w.entries.map(t=>'<div class="tx"><span class="ico">↙</span><div><b>'+escapeHtml(t.description)+'</b><small>'+new Date(t.createdAt).toLocaleString('ru-RU')+'</small></div><strong>'+money(Number(t.amount))+'</strong></div>').join(''):'<div class="empty"><b>Пока нет операций</b>История появится после движения средств.</div>';
  $('#wallet .note').textContent='Доступный баланс и резерв загружены из PostgreSQL. Реальные пополнения и выплаты не активированы, пока не настроен платёжный провайдер.';
 }catch(err){$('#balance').textContent='—';$('#week').textContent='—';$('#total').textContent='—';$('#walletConnectionState').textContent='● Ошибка загрузки';$('#transactions').innerHTML='<div class="empty">'+escapeHtml(err.message)+'</div>'}
}
function profile(){
 const user=TaskoraAPI.getUser();
 $('#profileName').textContent=user?.displayName||'Аккаунт не подключён';
 $('#accountStatusLabel').textContent=user?user.email:(TaskoraAPI.getBase()?'API подключён. Войди или создай аккаунт.':'Подключи сервис и войди в аккаунт.');
 $('#adminReports').style.display=user&&['MODERATOR','ADMIN'].includes(user.role)?'flex':'none';
 $('#adminSupport').style.display=user&&['MODERATOR','ADMIN'].includes(user.role)?'flex':'none';
 $('#doneCount').textContent='—';
 if(user)TaskoraAPI.activity().then(d=>{
  const completed=(d.applications||[]).filter(x=>x.status==='COMPLETED').length+(d.contracts||[]).filter(x=>x.status==='APPROVED').length;
  $('#doneCount').textContent=String(completed);
 }).catch(()=>{});
}
$('#withdraw').onclick=()=>modal('<h3>Вывод средств</h3><p>Выплаты пока недоступны: провайдер выплат и проверка реквизитов не настроены.</p><button class="btn dark" style="width:100%" data-close>Понятно</button>');
$('#history').onclick=()=>$('#transactions').scrollIntoView({behavior:'smooth'});
$('#edit').onclick=()=>{
 const user=TaskoraAPI.getUser();if(!user){toast('Сначала войди в аккаунт');return}
 modal('<h3>Личные данные</h3><label>Имя</label><input id="newName" maxlength="48" value="'+escapeHtml(user.displayName)+'"><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="saveName">Сохранить</button></div>');
 $('#saveName').onclick=async()=>{
  const name=$('#newName').value.trim();if(name.length<2){toast('Имя должно содержать не менее двух символов');return}
  try{await TaskoraAPI.updateProfile({displayName:name});close();updateApiProfile();profile();toast('Профиль обновлён')}
  catch(err){toast(err.message)}
 };
};
async function openProofSubmit(applicationId){
 modal('<h3>Отправить результат</h3><p>Добавь ссылку на выполненную работу или подтверждение. После проверки заказчик сможет подтвердить оплату.</p><label>Ссылка на результат</label><input id="proofUrl" type="url" placeholder="https://…"><label>Комментарий</label><textarea id="proofNote" maxlength="2000" placeholder="Кратко опиши, что сделано"></textarea><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="sendProof">Отправить</button></div>');
 $('#sendProof').onclick=async()=>{try{await TaskoraAPI.submitTaskApplication(applicationId,$('#proofUrl').value.trim(),$('#proofNote').value.trim());toast('Результат отправлен заказчику');close()}catch(err){toast(err.message)}};
}
$('#myTasks').onclick=async()=>{
 if(!TaskoraAPI.getToken()){modal('<h3>Мои задания</h3><p>Войди в аккаунт, чтобы видеть задания и их статусы на сервере.</p><button class="btn dark" style="width:100%" data-close>Закрыть</button>');return}
 modal('<h3>Мои задания</h3><p>Загружаем данные…</p>');
 try{
  const d=await TaskoraAPI.activity();
  const workerRows=(d.applications||[]).map(x=>'<div style="padding:12px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(x.task.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin:5px 0">Отклик: '+escapeHtml(x.status)+' · '+money(Number(x.task.reward))+'</small>'+(x.status==='ACCEPTED'?'<button class="mini" data-submit-proof="'+escapeHtml(x.id)+'">Отправить результат</button>':'')+(x.task?.ownerId?'<button class="mini" data-start-chat="'+escapeHtml(x.task.ownerId)+'" data-task-chat="'+escapeHtml(x.task.id)+'">Написать заказчику</button>':'')+'</div>').join('');
  const ownerRows=(d.ownedTasks||[]).map(t=>'<div style="padding:12px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(t.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin:5px 0">Задание: '+escapeHtml(t.status)+' · '+money(Number(t.reward))+'</small>'+(t.applications||[]).map(x=>'<div style="padding:8px 0 8px 12px;border-left:2px solid #e5eee7"><small>'+escapeHtml(x.user.displayName)+' · '+escapeHtml(x.status)+'</small>'+(x.status==='PENDING'?'<button class="mini" data-accept-app="'+escapeHtml(x.id)+'">Выбрать исполнителя</button>':'')+'<button class="mini" data-start-chat="'+escapeHtml(x.user.id)+'" data-task-chat="'+escapeHtml(t.id)+'">Написать</button>'+(x.status==='SUBMITTED'?'<button class="mini" data-approve-app="'+escapeHtml(x.id)+'">Принять и оплатить</button>':'')+(x.proofUrl?'<a href="'+escapeHtml(x.proofUrl)+'" target="_blank" rel="noopener" style="display:block;font-size:10px;margin-top:5px">Открыть результат</a>':'')+'</div>').join('')+'</div>').join('');
  $('#modal').innerHTML='<h3>Мои задания</h3><h4 style="font:700 13px system-ui">Я исполнитель</h4>'+(workerRows||'<p>Пока нет откликов на задания.</p>')+'<h4 style="font:700 13px system-ui;margin-top:18px">Я заказчик</h4>'+(ownerRows||'<p>Ты ещё не публиковал задания.</p>')+'<button class="btn light" style="width:100%;margin-top:14px" data-close>Закрыть</button>';
  $$('[data-close]').forEach(b=>b.onclick=close);
  $$('[data-start-chat]').forEach(b=>b.onclick=()=>startTaskoraConversation(b.dataset.startChat,b.dataset.projectChat,b.dataset.taskChat));
  $$('[data-submit-proof]').forEach(b=>b.onclick=()=>openProofSubmit(b.dataset.submitProof));
  $$('[data-accept-app]').forEach(b=>b.onclick=async()=>{try{await TaskoraAPI.acceptTaskApplication(b.dataset.acceptApp);toast('Исполнитель выбран');$('#myTasks').click()}catch(err){toast(err.message)}});
  $$('[data-approve-app]').forEach(b=>b.onclick=async()=>{try{await TaskoraAPI.approveTaskApplication(b.dataset.approveApp);toast('Работа принята, средства перечислены');await syncMarketplace();$('#myTasks').click()}catch(err){toast(err.message)}});
 }catch(err){$('#modal').innerHTML='<h3>Мои задания</h3><p>'+escapeHtml(err.message)+'</p><button class="btn dark" data-close>Закрыть</button>';$$('[data-close]').forEach(b=>b.onclick=close)}
};
$('#myResponses').onclick=async()=>{
 if(!TaskoraAPI.getToken()){modal('<h3>Мои отклики</h3><p>Войди в аккаунт, чтобы видеть отклики и проекты.</p><button class="btn dark" data-close>Закрыть</button>');return}
 modal('<h3>Фриланс и отклики</h3><p>Загружаем данные…</p>');
 try{
  const d=await TaskoraAPI.activity();
  const myRows=(d.proposals||[]).map(x=>'<div style="padding:10px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(x.project.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin-top:5px">Твой отклик: '+escapeHtml(x.status)+' · '+money(Number(x.amount))+'</small>'+(x.project.ownerId?'<button class="mini" data-start-chat="'+escapeHtml(x.project.ownerId)+'" data-project-chat="'+escapeHtml(x.project.id)+'">Написать заказчику</button>':'')+'</div>').join('');
  const ownerRows=(d.ownedProjects||[]).map(p=>'<div style="padding:10px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(p.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin:5px 0">Проект: '+escapeHtml(p.status)+'</small>'+(p.proposals||[]).map(x=>'<div style="padding:8px 0 8px 12px;border-left:2px solid #e5eee7"><small>'+escapeHtml(x.user.displayName)+' · '+money(Number(x.amount))+' · '+escapeHtml(x.status)+'</small>'+(x.status==='PENDING'?'<button class="mini" data-accept-proposal="'+escapeHtml(x.id)+'" data-project-id="'+escapeHtml(p.id)+'">Выбрать исполнителя</button>':'')+'<button class="mini" data-start-chat="'+escapeHtml(x.user.id)+'" data-project-chat="'+escapeHtml(p.id)+'">Написать</button>'+'</div>').join('')+'</div>').join('');
  const contractRows=(d.contracts||[]).map(c=>'<div style="padding:10px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(c.project.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin:5px 0">Договор: '+escapeHtml(c.status)+' · '+money(Number(c.amount))+'</small>'+(c.status==='ACTIVE'&&c.freelancerId===TaskoraAPI.getUser()?.id?'<button class="mini" data-submit-contract="'+escapeHtml(c.id)+'">Сдать работу</button>':'')+(c.status==='SUBMITTED'&&c.clientId===TaskoraAPI.getUser()?.id?'<button class="mini" data-approve-contract="'+escapeHtml(c.id)+'">Принять работу и оплатить</button>':'')+'<button class="mini" data-start-chat="'+escapeHtml(c.clientId===TaskoraAPI.getUser()?.id?c.freelancerId:c.clientId)+'" data-project-chat="'+escapeHtml(c.projectId)+'">Открыть чат</button>'+'</div>').join('');
  $('#modal').innerHTML='<h3>Фриланс и отклики</h3><h4 style="font:700 13px system-ui">Мои отклики</h4>'+(myRows||'<p>Пока нет откликов.</p>')+'<h4 style="font:700 13px system-ui;margin-top:18px">Мои проекты и кандидаты</h4>'+(ownerRows||'<p>Ты ещё не публиковал проекты.</p>')+'<h4 style="font:700 13px system-ui;margin-top:18px">Договоры</h4>'+(contractRows||'<p>Активных договоров пока нет.</p>')+'<button class="btn light" style="width:100%;margin-top:14px" data-close>Закрыть</button>';
  $$('[data-close]').forEach(b=>b.onclick=close);
  $$('[data-start-chat]').forEach(b=>b.onclick=()=>startTaskoraConversation(b.dataset.startChat,b.dataset.projectChat,b.dataset.taskChat));
  $$('[data-accept-proposal]').forEach(b=>b.onclick=async()=>{try{await TaskoraAPI.acceptProposal(b.dataset.projectId,b.dataset.acceptProposal);toast('Предложение принято, бюджет зарезервирован');$('#myResponses').click()}catch(err){toast(err.message)}});
  $$('[data-submit-contract]').forEach(b=>b.onclick=async()=>{modal('<h3>Сдать работу</h3><label>Комментарий к результату</label><textarea id="contractNote" placeholder="Что выполнено?"></textarea><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="sendContract">Отправить</button></div>');$('#sendContract').onclick=async()=>{try{await TaskoraAPI.submitContract(b.dataset.submitContract,$('#contractNote').value.trim());toast('Работа отправлена заказчику');$('#myResponses').click()}catch(err){toast(err.message)}}});
  $$('[data-approve-contract]').forEach(b=>b.onclick=async()=>{try{await TaskoraAPI.approveContract(b.dataset.approveContract);toast('Работа принята, оплата перечислена');$('#myResponses').click()}catch(err){toast(err.message)}});
 }catch(err){$('#modal').innerHTML='<h3>Фриланс и отклики</h3><p>'+escapeHtml(err.message)+'</p><button class="btn dark" data-close>Закрыть</button>';$$('[data-close]').forEach(b=>b.onclick=close)}
};
function openReport(type,id){
 if(!TaskoraAPI.getToken()){toast('Войди в аккаунт, чтобы отправить жалобу');return}
 modal('<h3>Пожаловаться</h3><p>Жалоба попадёт в очередь модерации. Не отправляй личные или платёжные данные.</p><label>Причина</label><select id="reportReason"><option value="SCAM">Мошенничество</option><option value="SPAM">Спам</option><option value="ABUSE">Оскорбления или угрозы</option><option value="FRAUD">Поддельная публикация</option><option value="OTHER">Другое</option></select><label>Подробности</label><textarea id="reportDetails" maxlength="2000" placeholder="Кратко опиши проблему"></textarea><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="sendReport">Отправить</button></div>');
 $('#sendReport').onclick=async()=>{
  try{await TaskoraAPI.submitReport(type,id,$('#reportReason').value,$('#reportDetails').value.trim());close();toast('Жалоба отправлена модераторам')}
  catch(err){toast(err.message)}
 };
}
function wireReportButtons(){
 $$('[data-report-type]').forEach(b=>b.onclick=()=>openReport(b.dataset.reportType,b.dataset.reportId));
}
async function openAdminReports(){
 const user=TaskoraAPI.getUser();
 if(!user||!['MODERATOR','ADMIN'].includes(user.role)){toast('Нет доступа к модерации');return}
 modal('<h3>Очередь модерации</h3><p>Загружаем жалобы…</p>');
 try{
  const {items=[]}=await TaskoraAPI.adminReports();
  const rows=items.map(r=>'<article class="item" style="margin:10px 0"><div class="info"><b>'+escapeHtml(r.reason)+' · '+escapeHtml(r.targetType)+'</b><small>'+escapeHtml(r.status)+' · '+escapeHtml(r.author?.displayName||'Участник')+' · '+new Date(r.createdAt).toLocaleString('ru-RU')+'</small><small>'+escapeHtml(r.details||'Без дополнительных подробностей')+'</small><small>ID объекта: '+escapeHtml(r.targetId)+'</small></div><div class="side"><button class="mini" data-report-state="REVIEWING" data-report-id="'+escapeHtml(r.id)+'">В работу</button><button class="mini" data-report-state="RESOLVED" data-report-id="'+escapeHtml(r.id)+'">Решено</button><button class="mini" data-report-state="DISMISSED" data-report-id="'+escapeHtml(r.id)+'">Отклонить</button></div></article>').join('');
  $('#modal').innerHTML='<h3>Очередь модерации</h3>'+(rows||'<div class="empty">Новых жалоб нет.</div>')+'<button class="btn light" style="width:100%;margin-top:14px" data-close>Закрыть</button>';
  $$('[data-close]').forEach(b=>b.onclick=close);
  $$('[data-report-state]').forEach(b=>b.onclick=async()=>{try{await TaskoraAPI.updateReport(b.dataset.reportId,b.dataset.reportState);toast('Статус жалобы обновлён');await openAdminReports()}catch(err){toast(err.message)}});
 }catch(err){$('#modal').innerHTML='<h3>Очередь модерации</h3><p>'+escapeHtml(err.message)+'</p><button class="btn dark" data-close>Закрыть</button>';$$('[data-close]').forEach(b=>b.onclick=close)}
}
$('#adminReports').onclick=openAdminReports;
async function openSupportQueue(){
 const user=TaskoraAPI.getUser();
 if(!user||!['MODERATOR','ADMIN'].includes(user.role)){toast('Нет доступа к поддержке');return}
 modal('<h3>Очередь поддержки</h3><p>Загружаем обращения…</p>');
 try{
  const {items=[]}=await TaskoraAPI.supportTickets();
  const rows=items.map(t=>'<article class="empty" style="margin:8px 0"><b>'+escapeHtml(t.title)+'</b><small style="display:block;color:var(--muted);margin:5px 0">'+escapeHtml(t.user?.displayName||'Участник')+' · '+escapeHtml(t.category)+' · '+escapeHtml(t.status)+'</small><p>'+escapeHtml(t.message)+'</p><div class="row"><button class="mini" data-ticket-status="IN_PROGRESS" data-ticket-id="'+escapeHtml(t.id)+'">В работу</button><button class="mini" data-ticket-status="RESOLVED" data-ticket-id="'+escapeHtml(t.id)+'">Решено</button><button class="mini" data-ticket-status="CLOSED" data-ticket-id="'+escapeHtml(t.id)+'">Закрыть</button></div></article>').join('');
  $('#modal').innerHTML='<h3>Очередь поддержки</h3>'+(rows||'<div class="empty">Открытых обращений нет.</div>')+'<button class="btn light" style="width:100%;margin-top:14px" data-close>Закрыть</button>';
  $$('[data-close]').forEach(b=>b.onclick=close);
  $$('[data-ticket-status]').forEach(b=>b.onclick=async()=>{try{await TaskoraAPI.updateSupportTicket(b.dataset.ticketId,b.dataset.ticketStatus);toast('Статус обращения обновлён');await openSupportQueue()}catch(err){toast(err.message)}});
 }catch(err){$('#modal').innerHTML='<h3>Очередь поддержки</h3><p>'+escapeHtml(err.message)+'</p><button class="btn dark" data-close>Закрыть</button>';$$('[data-close]').forEach(b=>b.onclick=close)}
}
$('#adminSupport').onclick=openSupportQueue;
$('#help').onclick=async()=>{
 if(!TaskoraAPI.getToken()){modal('<h3>Центр помощи</h3><p>Чтобы создать обращение, сначала подключи сервер и войди в аккаунт.</p><div class="empty"><b>Мини-задания</b>Заказчик резервирует награду при публикации. После выполнения отправь ссылку на результат; заказчик проверяет её и подтверждает выплату.</div><div class="empty"><b>Фриланс-проекты</b>Заказчик выбирает предложение и резервирует сумму договора. Исполнитель сдаёт работу, заказчик принимает результат и подтверждает оплату.</div><div class="empty"><b>Безопасность</b>Не передавай пароль, коды подтверждения или платёжные данные другим участникам.</div><button class="btn dark" style="width:100%" data-close>Закрыть</button>');return}
 modal('<h3>Центр помощи</h3><p>Обращения сохраняются в системе. Не отправляй пароли, коды подтверждения или данные банковской карты.</p><div class="empty"><b>Безопасная сделка</b>Деньги резервируются до приёмки результата. Не подтверждай завершение, пока не проверил работу.</div><h4 style="font:700 13px system-ui;margin:16px 0 8px">Новое обращение</h4><label>Тема</label><input id="supportTitle" maxlength="120" placeholder="Например, не могу отправить результат"><label>Категория</label><select id="supportCategory"><option value="ACCOUNT">Аккаунт</option><option value="TASK">Мини-задание</option><option value="PROJECT">Фриланс-проект</option><option value="PAYMENT">Баланс и оплата</option><option value="SAFETY">Безопасность</option><option value="OTHER">Другое</option></select><label>Описание проблемы</label><textarea id="supportMessage" maxlength="4000" placeholder="Опиши, что произошло"></textarea><button class="btn dark" id="createSupportTicket" style="width:100%">Отправить обращение</button><h4 style="font:700 13px system-ui;margin:18px 0 8px">Мои обращения</h4><div id="supportTicketList"><div class="empty">Загружаем обращения…</div></div><button class="btn light" data-close style="width:100%;margin-top:14px">Закрыть</button>');
 const renderTickets=async()=>{
  try{
   const {items=[]}=await TaskoraAPI.supportTickets();
   $('#supportTicketList').innerHTML=items.map(t=>'<div class="empty" style="margin:8px 0"><b>'+escapeHtml(t.title)+'</b><small style="display:block;color:var(--muted);margin:5px 0">'+escapeHtml(t.category)+' · '+escapeHtml(t.status)+' · '+new Date(t.createdAt).toLocaleString('ru-RU')+'</small><span>'+escapeHtml(t.message)+'</span></div>').join('')||'<div class="empty">Обращений пока нет.</div>';
  }catch(err){$('#supportTicketList').innerHTML='<div class="empty">'+escapeHtml(err.message)+'</div>'}
 };
 renderTickets();
 $('#createSupportTicket').onclick=async()=>{
  const title=$('#supportTitle').value.trim(),message=$('#supportMessage').value.trim(),category=$('#supportCategory').value;
  if(title.length<5||message.length<20){toast('Укажи тему и опиши проблему минимум в 20 символах');return}
  try{await TaskoraAPI.createSupportTicket({title,message,category});$('#supportTitle').value='';$('#supportMessage').value='';toast('Обращение сохранено');await renderTickets()}
  catch(err){toast(err.message)}
 };
};

const escapeHtml=value=>String(value??'').replace(/[&<>"']/g,ch=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));
function renderStats(){const data=remoteStats;$('#statsTasks').textContent=data?Number(data.openTasks).toLocaleString('ru-RU'):'—';$('#statsProjects').textContent=data?Number(data.openProjects).toLocaleString('ru-RU'):'—';$('#statsPayout').textContent=data?money(Number(data.paidOut)):'—';}
async function startTaskoraConversation(recipientId, projectId, taskId){
 try{
  const result=await TaskoraAPI.startConversation(recipientId,projectId||undefined,taskId||undefined);
  if(!result.conversation?.id)throw new Error("Не удалось открыть переписку");
  close();
  await openTaskoraChat(result.conversation.id);
 }catch(err){toast(err.message)}
}
$('#messages').onclick=async()=>{
 if(!TaskoraAPI.getToken()){toast('Войди в аккаунт, чтобы открыть сообщения');return}
 modal('<h3>Сообщения</h3><p>Загружаем переписки…</p>');
 try{
  const data=await TaskoraAPI.conversations();
  const items=data.items||[];
  const rows=items.map(c=>{
   const other=(c.members||[]).find(m=>m.userId!==TaskoraAPI.getUser()?.id)?.user;
   const last=c.messages?.[0];
   return '<button class="chat-row" data-chat-id="'+escapeHtml(c.id)+'" style="width:100%;display:flex;gap:12px;align-items:center;text-align:left;border:0;border-bottom:1px solid var(--line);background:#fff;padding:13px 0"><span class="ico">✉</span><span style="flex:1;min-width:0"><b>'+escapeHtml(other?.displayName||'Собеседник')+'</b><small style="display:block;color:var(--muted);font-size:10px;margin-top:4px;overflow:hidden;text-overflow:ellipsis">'+escapeHtml(last?.body||'Начать переписку')+'</small></span><small style="color:var(--muted)">›</small></button>';
  }).join('');
  $('#modal').innerHTML='<h3>Сообщения</h3>'+(rows||'<div class="empty">Пока нет переписок. После отклика и начала работы здесь появятся чаты.</div>')+'<button class="btn light" style="width:100%;margin-top:14px" data-close>Закрыть</button>';
  $$('[data-close]').forEach(b=>b.onclick=close);
  $$('[data-chat-id]').forEach(b=>b.onclick=()=>openTaskoraChat(b.dataset.chatId));
 }catch(err){$('#modal').innerHTML='<h3>Сообщения</h3><p>'+escapeHtml(err.message)+'</p><button class="btn dark" data-close>Закрыть</button>';$$('[data-close]').forEach(b=>b.onclick=close)}
};
async function openTaskoraChat(conversationId){
 modal('<h3>Переписка</h3><p>Загружаем сообщения…</p>');
 try{
  const data=await TaskoraAPI.messages(conversationId);
  const items=data.items||[];
  const me=TaskoraAPI.getUser()?.id;
  const content=items.map(m=>'<div style="max-width:88%;margin:8px 0 8px '+(m.senderId===me?'auto':'0')+';padding:10px 12px;border-radius:13px;background:'+(m.senderId===me?'#eaf2ee':'#f5f7f4')+'"><small style="font-size:9px;color:var(--muted)">'+escapeHtml(m.sender?.displayName||'Участник')+'</small><div style="font-size:12px;line-height:1.5;white-space:pre-wrap;overflow-wrap:anywhere">'+escapeHtml(m.body)+'</div><small style="font-size:8px;color:var(--muted)">'+new Date(m.createdAt).toLocaleString('ru-RU')+'</small></div>').join('');
  $('#modal').innerHTML='<button class="text-btn" id="backChats">← Все сообщения</button><h3 style="margin-top:10px">Переписка</h3><div id="chatMessages" style="max-height:48vh;overflow:auto;padding:8px 0">'+(content||'<div class="empty">Сообщений пока нет.</div>')+'</div><label>Сообщение</label><textarea id="chatDraft" maxlength="4000" placeholder="Напиши сообщение…"></textarea><div class="modal-actions"><button class="btn light" id="chatCancel">Закрыть</button><button class="btn dark" id="chatSend">Отправить</button></div>';
  $('#backChats').onclick=()=>$('#messages').click();
  $('#chatCancel').onclick=close;
  $('#chatSend').onclick=async()=>{
   const body=$('#chatDraft').value.trim();
   if(!body)return;
   try{await TaskoraAPI.sendMessage(conversationId,body);await openTaskoraChat(conversationId)}
   catch(err){toast(err.message)}
  };
 }catch(err){$('#modal').innerHTML='<h3>Переписка</h3><p>'+escapeHtml(err.message)+'</p><button class="btn dark" data-close>Закрыть</button>';$$('[data-close]').forEach(b=>b.onclick=close)}
}

async function syncMarketplace(){
 if(!TaskoraAPI.getBase()){remoteTasks=[];remoteProjects=[];remoteStats=null;renderHome();renderTasks();renderProjects();renderStats();wallet();return}
 try{
  const [taskData,projectData,statsData]=await Promise.all([TaskoraAPI.listTasks(),TaskoraAPI.listProjects(),TaskoraAPI.stats()]);
  remoteTasks=(taskData.items||[]).map(mapTask);remoteProjects=(projectData.items||[]).map(mapProject);remoteStats=statsData;
  renderHome();renderTasks();renderProjects();renderStats();wallet();
 }catch(err){remoteTasks=[];remoteProjects=[];remoteStats=null;renderHome();renderTasks();renderProjects();renderStats();toast('Не удалось загрузить данные сервиса: '+err.message)}
}
$('#connectApiCTA').onclick=()=>$('#serverSettings').click();
$('#desktopMessages').onclick=()=>$('#messages').click();
$('#publishTask').onclick=()=>{
 if(!TaskoraAPI.getToken()){toast('Сначала войди в аккаунт');return}
 modal('<h3>Разместить мини-задание</h3><p>Вознаграждение резервируется на балансе до проверки результата.</p><label>Название</label><input id="taskTitle" maxlength="100" placeholder="Например, проверить карточки товаров"><label>Описание</label><textarea id="taskDescription" placeholder="Опиши, что нужно сделать (не менее 20 символов)"></textarea><label>Категория</label><select id="taskCategory"><option value="online">Онлайн</option><option value="design">Дизайн</option><option value="data">Данные</option><option value="local">На месте</option></select><label>Вознаграждение, ₽</label><input id="taskReward" type="number" min="1" placeholder="500"><label>Время выполнения, минут</label><input id="taskMinutes" type="number" min="1" placeholder="30"><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="submitTask">Опубликовать</button></div>');
 $('#submitTask').onclick=async()=>{
  const payload={title:$('#taskTitle').value.trim(),description:$('#taskDescription').value.trim(),category:$('#taskCategory').value,reward:Number($('#taskReward').value),estimatedMinutes:Number($('#taskMinutes').value)||undefined};
  if(payload.title.length<5||payload.description.length<20||!payload.reward||payload.reward<1){toast('Проверь название, описание и сумму');return}
  try{await TaskoraAPI.createTask(payload);close();await syncMarketplace();toast('Задание опубликовано и средства зарезервированы')}
  catch(err){toast(err.message)}
 };
};
function updateApiProfile(){
  const connected=!!TaskoraAPI.getBase();
  $('#serviceStatus').style.display=connected?'none':'flex';
  const user=TaskoraAPI.getUser();
  $('#serverState').textContent=connected?'Подключён: '+new URL(TaskoraAPI.getBase()).host:'API не настроен';
  $('#accountState').textContent=user?'Вошёл как '+user.displayName:'Войти или создать аккаунт';
  $('#accountStatusLabel').textContent=user?user.email:(connected?'API подключён. Войди или создай аккаунт.':'Подключи сервис и войди в аккаунт.');
  if(user){$('#profileName').textContent=user.displayName;}
}
$('#serverSettings').onclick=()=>modal('<h3>Подключение TASKORA</h3><p>Укажи HTTPS-адрес развернутого API. Адрес сервера можно изменить позже.</p><label>Адрес API</label><input id="apiBaseInput" type="url" placeholder="https://api.example.com" value="'+TaskoraAPI.getBase()+'"><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="saveApiBase">Подключить</button></div>');
document.addEventListener('click',e=>{
  if(e.target.id==='saveApiBase'){
    try{
      TaskoraAPI.configure($('#apiBaseInput').value);
      close();updateApiProfile();syncMarketplace();toast('Адрес API сохранён');
    }catch(err){toast(err.message)}
  }
});
$('#accountAccess').onclick=()=>{
  const user=TaskoraAPI.getUser();
  if(user){
    modal('<h3>Аккаунт</h3><p>Ты вошёл как <b>'+user.displayName+'</b><br>'+user.email+'</p><div class="modal-actions"><button class="btn light" data-close>Закрыть</button><button class="btn dark" id="logoutApi">Выйти</button></div>');
    return;
  }
  modal('<h3>Аккаунт TASKORA</h3><p>Войди или создай аккаунт. Нужен подключенный API-сервер.</p><div class="chiprow"><button class="chip active" id="loginMode">Вход</button><button class="chip" id="registerMode">Регистрация</button></div><div id="authFields"><label>Электронная почта</label><input id="authEmail" type="email" autocomplete="email" placeholder="name@example.com"><label>Пароль</label><input id="authPassword" type="password" autocomplete="current-password" placeholder="Не менее 10 символов"></div><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="submitAuth">Войти</button></div>');
  let mode='login';
  $('#loginMode').onclick=()=>{mode='login';$('#loginMode').classList.add('active');$('#registerMode').classList.remove('active');$('#authFields').innerHTML='<label>Электронная почта</label><input id="authEmail" type="email" autocomplete="email" placeholder="name@example.com"><label>Пароль</label><input id="authPassword" type="password" autocomplete="current-password" placeholder="Пароль">';$('#submitAuth').textContent='Войти'};
  $('#registerMode').onclick=()=>{mode='register';$('#registerMode').classList.add('active');$('#loginMode').classList.remove('active');$('#authFields').innerHTML='<label>Имя</label><input id="authName" maxlength="48" placeholder="Как тебя зовут?"><label>Электронная почта</label><input id="authEmail" type="email" autocomplete="email" placeholder="name@example.com"><label>Пароль</label><input id="authPassword" type="password" autocomplete="new-password" placeholder="Не менее 10 символов">';$('#submitAuth').textContent='Создать аккаунт'};
  $('#submitAuth').onclick=async()=>{
    const email=$('#authEmail').value.trim(),password=$('#authPassword').value;
    if(!TaskoraAPI.getBase()){toast('Сначала подключи API-сервер');return}
    try{
      const user=mode==='login'?await TaskoraAPI.login(email,password):await TaskoraAPI.register($('#authName').value.trim(),email,password);
      updateApiProfile();close();updateApiProfile();syncMarketplace();toast('Аккаунт подключён');
    }catch(err){toast(err.message)}
  };
};
document.addEventListener('click',e=>{
  if(e.target.id==='logoutApi'){TaskoraAPI.logout();close();updateApiProfile();toast('Выход выполнен')}
});
if(TaskoraAPI.getToken()){
  TaskoraAPI.me().then(()=>{updateApiProfile();profile()}).catch(()=>{TaskoraAPI.logout();updateApiProfile()});
}else{updateApiProfile();syncMarketplace();}

renderHome();renderTasks();renderProjects();wallet();profile();
