
const $=s=>document.querySelector(s),$$=s=>[...document.querySelectorAll(s)];const tasks=[{id:1,title:'Проверить карточки товаров',desc:'Сверить названия и характеристики 12 товаров',price:180,time:'15–20 мин',cat:'data',kind:'Онлайн',icon:'▦'},{id:2,title:'Оценить дизайн мобильного экрана',desc:'Выбрать лучший вариант интерфейса и объяснить почему',price:250,time:'10 мин',cat:'design',kind:'Дизайн',icon:'✳'},{id:3,title:'Сделать 5 фото витрин',desc:'Нужны свежие фотографии магазинов в центре города',price:450,time:'30 мин',cat:'local',kind:'На месте',icon:'⌖'},{id:4,title:'Расшифровать короткое аудио',desc:'Перевести запись на русском языке в текст',price:320,time:'20 мин',cat:'online',kind:'Онлайн',icon:'♫'},{id:5,title:'Проверить работу ссылки',desc:'Открыть страницу на телефоне и отметить ошибки',price:90,time:'5 мин',cat:'online',kind:'Онлайн',icon:'↗'},{id:6,title:'Подобрать 10 референсов',desc:'Найти примеры оформления для кофейни',price:500,time:'25 мин',cat:'design',kind:'Дизайн',icon:'◈'}];const projects=[{id:11,title:'Дизайн лендинга для кофейни',desc:'Нужен современный одностраничный сайт. Есть логотип и тексты.',price:12000,cat:'design',tags:['Figma','Landing'],client:'Coffee Lab',time:'3–5 дней',responses:8},{id:12,title:'Сверстать адаптивную страницу',desc:'HTML/CSS, аккуратная мобильная версия, без сложной анимации.',price:8500,cat:'dev',tags:['HTML','CSS'],client:'North Studio',time:'2–3 дня',responses:5},{id:13,title:'Написать описания 20 товаров',desc:'Короткие и понятные описания для интернет-магазина.',price:4000,cat:'text',tags:['Копирайтинг','Русский'],client:'Market Place',time:'2 дня',responses:12},{id:14,title:'Нарисовать набор иконок',desc:'12 простых иконок в едином минималистичном стиле.',price:6500,cat:'design',tags:['Иллюстрация','SVG'],client:'Bright Apps',time:'4 дня',responses:3},{id:15,title:'Собрать таблицу поставщиков',desc:'Найти контакты и заполнить таблицу по шаблону.',price:3000,cat:'other',tags:['Поиск','Excel'],client:'Retail Team',time:'1–2 дня',responses:16}];let s=JSON.parse(localStorage.getItem('taskora'))||{balance:0,total:0,done:[],responses:[],tx:[],newProjects:[],name:'Ливиу'};let remoteTasks=null,remoteProjects=null;
const allTasks=()=>remoteTasks||[...tasks];
const allProjects=()=>remoteProjects||[...projects,...s.newProjects];
const mapTask=t=>({id:t.id,title:t.title,desc:t.description,price:Number(t.reward),time:t.estimatedMinutes?(t.estimatedMinutes+' мин'):'Без срока',cat:t.category,kind:t.category,icon:'◦',remote:true});
const mapProject=p=>({id:p.id,title:p.title,desc:p.description,price:Number(p.budgetMax),budgetMin:Number(p.budgetMin),budgetMax:Number(p.budgetMax),cat:p.category,tags:[],client:p.owner?.displayName||'Заказчик',time:p.deadline?new Date(p.deadline).toLocaleDateString('ru-RU'):'Без срока',responses:p._count?.proposals||0,remote:true});const money=n=>n.toLocaleString('ru-RU')+' ₽';function save(){localStorage.setItem('taskora',JSON.stringify(s));wallet();profile()}function toast(t){let x=$('#toast');x.textContent=t;x.classList.add('show');setTimeout(()=>x.classList.remove('show'),2200)}function go(p){$$('.page').forEach(x=>x.classList.toggle('active',x.id===p));$$('.nav').forEach(x=>x.classList.toggle('active',x.dataset.page===p));window.scrollTo(0,0);if(p==='tasks')renderTasks();if(p==='freelance')renderProjects()}$$('.nav').forEach(b=>b.onclick=()=>go(b.dataset.page));$$('[data-go]').forEach(b=>b.onclick=()=>go(b.dataset.go));$('#quickProfile').onclick=()=>go('profile');function taskHTML(t){return '<article class="item"><span class="ico">'+t.icon+'</span><div class="info"><b>'+t.title+'</b><small>'+t.desc+'</small><div class="meta"><span class="tag">◷ '+t.time+'</span><span class="tag">'+t.kind+'</span></div></div><div class="side"><strong class="price">'+money(t.price)+'</strong><button class="mini" data-take="'+t.id+'">Взять</button></div></article>'}function renderHome(){$('#homeTasks').innerHTML=allTasks().slice(0,3).map(taskHTML).join('')||'<div class="empty">Пока нет открытых заданий.</div>';$('[data-take]').forEach(b=>b.onclick=()=>take(b.dataset.take))}let taskFilter='all';function renderTasks(){let a=allTasks().filter(t=>taskFilter==='all'||t.cat===taskFilter),sort=$('#sortTasks').value;if(sort==='price')a.sort((x,y)=>y.price-x.price);if(sort==='quick')a.sort((x,y)=>parseInt(x.time)-parseInt(y.time));$('#taskCount').textContent=a.length+' доступных заданий';$('#taskList').innerHTML=a.map(taskHTML).join('')||'<div class="empty">В этой категории пока нет заданий.</div>';$$('[data-take]').forEach(b=>b.onclick=()=>take(b.dataset.take))}$$('[data-filter]').forEach(b=>b.onclick=()=>{taskFilter=b.dataset.filter;$$('[data-filter]').forEach(x=>x.classList.toggle('active',x===b));renderTasks()});$('#sortTasks').onchange=renderTasks;function modal(h){$('#modal').innerHTML=h;$('#modalbg').classList.add('show');$$('[data-close]').forEach(b=>b.onclick=close)}function close(){$('#modalbg').classList.remove('show')}$('#modalbg').onclick=e=>{if(e.target.id==='modalbg')close()};function take(id){
 let t=allTasks().find(x=>String(x.id)===String(id));
 if(!t){toast('Задание больше недоступно');return}
 if(s.done.some(x=>String(x)===String(id))){toast('Задание уже добавлено');return}
 modal('<h3>Взять задание?</h3><p><b>'+t.title+'</b><br>'+t.desc+'<br><br>Вознаграждение: <b>'+money(t.price)+'</b>. После выполнения результат можно отправить на проверку.</p><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="confirm">Взять задание</button></div>');
 $('#confirm').onclick=async()=>{
  try{
   if(t.remote){await TaskoraAPI.applyTask(id);toast('Отклик отправлен на сервер')}
   else{s.done.push(id);save();toast('Добавлено в «Мои задания»')}
   close();
  }catch(err){toast(err.message)}
 };
}let pFilter='all';function renderProjects(){
 let a=allProjects().filter(p=>pFilter==='all'||p.cat===pFilter);
 $('#projectCount').textContent=a.length+' открытых проектов';
 $('#projectList').innerHTML=a.map(p=>'<article class="item"><span class="ico">↗</span><div class="info"><b>'+p.title+'</b><small>'+p.client+' · '+p.time+'</small><small>'+p.desc+'</small><div class="meta">'+(p.tags||[]).map(t=>'<span class="tag">'+t+'</span>').join('')+'</div></div><div class="side"><strong class="price">'+money(p.price)+'</strong><small style="font-size:9px;color:#87928a">'+p.responses+' откликов</small><button class="mini" data-res="'+p.id+'">Откликнуться</button></div></article>').join('')||'<div class="empty">Пока нет проектов в этой категории.</div>';
 $$('[data-res]').forEach(b=>b.onclick=()=>respond(b.dataset.res));
}$$('[data-pfilter]').forEach(b=>b.onclick=()=>{pFilter=b.dataset.pfilter;$$('[data-pfilter]').forEach(x=>x.classList.toggle('active',x===b));renderProjects()});function respond(id){
 let p=allProjects().find(x=>String(x.id)===String(id));
 if(!p){toast('Проект больше недоступен');return}
 if(s.responses.some(x=>String(x)===String(id))){toast('Ты уже откликнулся');return}
 modal('<h3>Отклик на проект</h3><p>'+p.title+' · бюджет '+money(p.price)+'</p>'+(p.remote?'<label>Твоё предложение, ₽</label><input id="proposalAmount" type="number" min="'+(p.budgetMin||100)+'" max="'+(p.budgetMax||p.price)+'" value="'+(p.budgetMax||p.price)+'">':'')+'<label>Расскажи, как выполнишь задачу</label><textarea id="responseText" placeholder="Твой опыт и план работы..."></textarea><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="send">Отправить</button></div>');
 $('#send').onclick=async()=>{
  const message=$('#responseText').value.trim();
  if(!message){toast('Добавь сообщение');return}
  try{
   if(p.remote){await TaskoraAPI.propose(id,Number($('#proposalAmount').value),message);toast('Отклик отправлен на сервер')}
   else{s.responses.push(id);save();toast('Отклик сохранён на устройстве')}
   close();
  }catch(err){toast(err.message)}
 };
}$('#publish').onclick=()=>modal('<h3>Разместить проект</h3><p>Опиши работу, которую хочешь поручить исполнителю.</p><label>Название</label><input id="newTitle" placeholder="Например, создать логотип"><label>Описание</label><textarea id="newDesc" placeholder="Что нужно сделать?"></textarea><label>Категория</label><select id="newCat"><option value="design">Дизайн</option><option value="dev">Разработка</option><option value="text">Тексты</option><option value="other">Другое</option></select><label>Бюджет, ₽</label><input id="newPrice" type="number" placeholder="5000"><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="create">Опубликовать</button></div>');document.addEventListener('click',async e=>{if(e.target.id==='create'){let title=$('#newTitle').value.trim(),desc=$('#newDesc').value.trim(),price=+$('#newPrice').value;if(!title||desc.length<(TaskoraAPI.getToken()?30:1)||price<100){toast('Заполни поля. Описание — не менее 30 символов, бюджет от 100 ₽');return}try{if(TaskoraAPI.getToken()){await TaskoraAPI.createProject({title,description:desc,category:$('#newCat').value,budgetMin:price,budgetMax:price});await syncMarketplace();toast('Проект опубликован на сервере')}else{s.newProjects.push({id:Date.now(),title,desc,price,cat:$('#newCat').value,tags:['Новый проект'],client:s.name,time:'По договорённости',responses:0});save();renderProjects();toast('Проект добавлен локально')}}catch(err){toast(err.message)}close()}});function wallet(){
 if(TaskoraAPI.getToken()){
  TaskoraAPI.getWallet().then(({wallet:w})=>{
   if(!w)return;
   $('#balance').textContent=money(Number(w.balance));
   $('#week').textContent='—';$('#total').textContent='—';
   $('#transactions').innerHTML=w.entries?.length?w.entries.map(t=>'<div class="tx"><span class="ico">↙</span><div><b>'+t.description+'</b><small>'+new Date(t.createdAt).toLocaleString('ru-RU')+'</small></div><strong>'+money(Number(t.amount))+'</strong></div>').join(''):'<div class="empty"><b>Пока нет операций</b>Операции появятся после движения средств.</div>';
   $('#wallet .note').textContent='Баланс загружен с сервера. Пополнение и вывод станут доступны после подключения платёжных провайдеров.';
  }).catch(()=>{$('#balance').textContent='—';$('#transactions').innerHTML='<div class="empty">Не удалось загрузить баланс с сервера.</div>'});
  return;
 }
 $('#balance').textContent=money(s.balance);$('#week').textContent=money(s.total);$('#total').textContent=money(s.total);
 $('#wallet .note').textContent='Демо-кошелёк: операции сохраняются только на этом устройстве. Реальные переводы не подключены.';
 $('#transactions').innerHTML=s.tx.length?s.tx.slice().reverse().map(t=>'<div class="tx"><span class="ico">↙</span><div><b>'+t.title+'</b><small>'+t.date+'</small></div><strong>+'+money(t.amount)+'</strong></div>').join(''):'<div class="empty"><b>Пока нет операций</b>Здесь появятся начисления за задания.</div>';
}function profile(){$('#profileName').textContent=s.name;$('#doneCount').textContent=s.done.length}$('#withdraw').onclick=()=>modal('<h3>Вывод средств</h3><p>Баланс: <b>'+money(s.balance)+'</b></p><p>Демонстрационный режим: реальные выплаты пока не подключены. Позже здесь появится выбор платёжного метода и подтверждение реквизитов.</p><button class="btn dark" style="width:100%" data-close>Понятно</button>');$('#history').onclick=()=>$('#transactions').scrollIntoView({behavior:'smooth'});$('#edit').onclick=()=>modal('<h3>Личные данные</h3><label>Имя</label><input id="newName" value="'+s.name+'"><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="saveName">Сохранить</button></div>');document.addEventListener('click',async e=>{if(e.target.id==='saveName'){let n=$('#newName').value.trim();if(n){try{if(TaskoraAPI.getToken()){const user=await TaskoraAPI.updateProfile({displayName:n});s.name=user.displayName;updateApiProfile()}else{s.name=n}save();close();toast('Профиль обновлён')}catch(err){toast(err.message)}}}});async function openProofSubmit(applicationId){
 modal('<h3>Отправить результат</h3><p>Добавь ссылку на выполненную работу или подтверждение. После проверки заказчик сможет подтвердить оплату.</p><label>Ссылка на результат</label><input id="proofUrl" type="url" placeholder="https://…"><label>Комментарий</label><textarea id="proofNote" maxlength="2000" placeholder="Кратко опиши, что сделано"></textarea><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="sendProof">Отправить</button></div>');
 $('#sendProof').onclick=async()=>{try{await TaskoraAPI.submitTaskApplication(applicationId,$('#proofUrl').value.trim(),$('#proofNote').value.trim());toast('Результат отправлен заказчику');close()}catch(err){toast(err.message)}};
}
$('#myTasks').onclick=async()=>{
 if(!TaskoraAPI.getToken()){modal('<h3>Мои задания</h3><p>Войди в аккаунт, чтобы видеть задания и их статусы на сервере.</p><button class="btn dark" style="width:100%" data-close>Закрыть</button>');return}
 modal('<h3>Мои задания</h3><p>Загружаем данные…</p>');
 try{
  const d=await TaskoraAPI.activity();
  const workerRows=(d.applications||[]).map(x=>'<div style="padding:12px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(x.task.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin:5px 0">Отклик: '+escapeHtml(x.status)+' · '+money(Number(x.task.reward))+'</small>'+(x.status==='ACCEPTED'?'<button class="mini" data-submit-proof="'+escapeHtml(x.id)+'">Отправить результат</button>':'')+'</div>').join('');
  const ownerRows=(d.ownedTasks||[]).map(t=>'<div style="padding:12px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(t.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin:5px 0">Задание: '+escapeHtml(t.status)+' · '+money(Number(t.reward))+'</small>'+(t.applications||[]).map(x=>'<div style="padding:8px 0 8px 12px;border-left:2px solid #e5eee7"><small>'+escapeHtml(x.user.displayName)+' · '+escapeHtml(x.status)+'</small>'+(x.status==='PENDING'?'<button class="mini" data-accept-app="'+escapeHtml(x.id)+'">Выбрать исполнителя</button>':'')+(x.status==='SUBMITTED'?'<button class="mini" data-approve-app="'+escapeHtml(x.id)+'">Принять и оплатить</button>':'')+(x.proofUrl?'<a href="'+escapeHtml(x.proofUrl)+'" target="_blank" rel="noopener" style="display:block;font-size:10px;margin-top:5px">Открыть результат</a>':'')+'</div>').join('')+'</div>').join('');
  $('#modal').innerHTML='<h3>Мои задания</h3><h4 style="font:700 13px Manrope">Я исполнитель</h4>'+(workerRows||'<p>Пока нет откликов на задания.</p>')+'<h4 style="font:700 13px Manrope;margin-top:18px">Я заказчик</h4>'+(ownerRows||'<p>Ты ещё не публиковал задания.</p>')+'<button class="btn light" style="width:100%;margin-top:14px" data-close>Закрыть</button>';
  $$('[data-close]').forEach(b=>b.onclick=close);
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
  const myRows=(d.proposals||[]).map(x=>'<div style="padding:10px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(x.project.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin-top:5px">Твой отклик: '+escapeHtml(x.status)+' · '+money(Number(x.amount))+'</small></div>').join('');
  const ownerRows=(d.ownedProjects||[]).map(p=>'<div style="padding:10px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(p.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin:5px 0">Проект: '+escapeHtml(p.status)+'</small>'+(p.proposals||[]).map(x=>'<div style="padding:8px 0 8px 12px;border-left:2px solid #e5eee7"><small>'+escapeHtml(x.user.displayName)+' · '+money(Number(x.amount))+' · '+escapeHtml(x.status)+'</small>'+(x.status==='PENDING'?'<button class="mini" data-accept-proposal="'+escapeHtml(x.id)+'" data-project-id="'+escapeHtml(p.id)+'">Выбрать исполнителя</button>':'')+'</div>').join('')+'</div>').join('');
  const contractRows=(d.contracts||[]).map(c=>'<div style="padding:10px 0;border-bottom:1px solid var(--line)"><b>'+escapeHtml(c.project.title)+'</b><small style="display:block;color:var(--muted);font-size:10px;margin:5px 0">Договор: '+escapeHtml(c.status)+' · '+money(Number(c.amount))+'</small>'+(c.status==='ACTIVE'&&c.freelancerId===TaskoraAPI.getUser()?.id?'<button class="mini" data-submit-contract="'+escapeHtml(c.id)+'">Сдать работу</button>':'')+(c.status==='SUBMITTED'&&c.clientId===TaskoraAPI.getUser()?.id?'<button class="mini" data-approve-contract="'+escapeHtml(c.id)+'">Принять работу и оплатить</button>':'')+'</div>').join('');
  $('#modal').innerHTML='<h3>Фриланс и отклики</h3><h4 style="font:700 13px Manrope">Мои отклики</h4>'+(myRows||'<p>Пока нет откликов.</p>')+'<h4 style="font:700 13px Manrope;margin-top:18px">Мои проекты и кандидаты</h4>'+(ownerRows||'<p>Ты ещё не публиковал проекты.</p>')+'<h4 style="font:700 13px Manrope;margin-top:18px">Договоры</h4>'+(contractRows||'<p>Активных договоров пока нет.</p>')+'<button class="btn light" style="width:100%;margin-top:14px" data-close>Закрыть</button>';
  $$('[data-close]').forEach(b=>b.onclick=close);
  $$('[data-accept-proposal]').forEach(b=>b.onclick=async()=>{try{await TaskoraAPI.acceptProposal(b.dataset.projectId,b.dataset.acceptProposal);toast('Предложение принято, бюджет зарезервирован');$('#myResponses').click()}catch(err){toast(err.message)}});
  $$('[data-submit-contract]').forEach(b=>b.onclick=async()=>{modal('<h3>Сдать работу</h3><label>Комментарий к результату</label><textarea id="contractNote" placeholder="Что выполнено?"></textarea><div class="modal-actions"><button class="btn light" data-close>Отмена</button><button class="btn dark" id="sendContract">Отправить</button></div>');$('#sendContract').onclick=async()=>{try{await TaskoraAPI.submitContract(b.dataset.submitContract,$('#contractNote').value.trim());toast('Работа отправлена заказчику');$('#myResponses').click()}catch(err){toast(err.message)}}});
  $$('[data-approve-contract]').forEach(b=>b.onclick=async()=>{try{await TaskoraAPI.approveContract(b.dataset.approveContract);toast('Работа принята, оплата перечислена');$('#myResponses').click()}catch(err){toast(err.message)}});
 }catch(err){$('#modal').innerHTML='<h3>Фриланс и отклики</h3><p>'+escapeHtml(err.message)+'</p><button class="btn dark" data-close>Закрыть</button>';$$('[data-close]').forEach(b=>b.onclick=close)}
};
$('#help').onclick=()=>modal('<h3>Помощь</h3><p>Центр поддержки будет подключён вместе с серверной частью.</p><button class="btn dark" style="width:100%" data-close>Закрыть</button>');

const escapeHtml=value=>String(value??'').replace(/[&<>"']/g,ch=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));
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
  $('[data-close]').forEach(b=>b.onclick=close);
  $('[data-chat-id]').forEach(b=>b.onclick=()=>openTaskoraChat(b.dataset.chatId));
 }catch(err){$('#modal').innerHTML='<h3>Сообщения</h3><p>'+escapeHtml(err.message)+'</p><button class="btn dark" data-close>Закрыть</button>';$('[data-close]').forEach(b=>b.onclick=close)}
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
 }catch(err){$('#modal').innerHTML='<h3>Переписка</h3><p>'+escapeHtml(err.message)+'</p><button class="btn dark" data-close>Закрыть</button>';$('[data-close]').forEach(b=>b.onclick=close)}
}

async function syncMarketplace(){
  if(!TaskoraAPI.getBase()) return;
  try {
    const [taskData, projectData] = await Promise.all([TaskoraAPI.listTasks(), TaskoraAPI.listProjects()]);
    remoteTasks = (taskData.items || []).map(mapTask);
    remoteProjects = (projectData.items || []).map(mapProject);
    renderHome(); renderTasks(); renderProjects(); wallet();
  } catch(err) {
    remoteTasks = null; remoteProjects = null;
    toast('Сервер пока недоступен: ' + err.message);
  }
}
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
  const user=TaskoraAPI.getUser();
  $('#serverState').textContent=connected?'Подключён: '+new URL(TaskoraAPI.getBase()).host:'API не настроен';
  $('#accountState').textContent=user?'Вошёл как '+user.displayName:'Войти или создать аккаунт';
  if(user){s.name=user.displayName;$('#profileName').textContent=user.displayName;}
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
      s.name=user.displayName;save();close();updateApiProfile();syncMarketplace();toast('Аккаунт подключён');
    }catch(err){toast(err.message)}
  };
};
document.addEventListener('click',e=>{
  if(e.target.id==='logoutApi'){TaskoraAPI.logout();close();updateApiProfile();toast('Выход выполнен')}
});
if(TaskoraAPI.getToken()){
  TaskoraAPI.me().then(user=>{s.name=user.displayName;save();updateApiProfile()}).catch(()=>{TaskoraAPI.logout();updateApiProfile()});
}else{updateApiProfile();if(TaskoraAPI.getBase())syncMarketplace();}

renderHome();renderTasks();renderProjects();wallet();profile();
