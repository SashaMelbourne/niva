// Sample weeks are replayed from the same starting resources as free play.
const Routes = {
  "Хозяйство": [
    "mow drink seal heat porridge feed breed sow rest sow sow fill water drink sleep",
    "heat porridge drink feed milk grain shift fill drink porridge sleep",
    "drink wood heat porridge feed kid breed pick sell sow sow sow fill water drink cook sleep",
    "stew drink heat grain feed milk fence fill water drink porridge sleep",
    "drink fill heat porridge feed kid breed pick sell sow sow sow grain drink cook sleep",
    "stew drink wood heat feed milk pump drink water porridge sleep",
    "drink heat porridge feed kid breed pick sell grain drink cook sleep"
  ],
  "Водитель": [
    "mow drink shift seal heat porridge fill drink sleep",
    "heat porridge drink fence shift grain drink fill porridge wood sleep",
    "drink heat porridge drive shift fill drink porridge sleep",
    "drink heat grain porridge rack fuel drive fill drink porridge sleep",
    "drink heat porridge fuel drive grain fill drink porridge sleep",
    "drink wood heat porridge fuel drive grain fill drink porridge sleep",
    "heat drink porridge fuel drive shift fill drink porridge sleep"
  ],
  "Наёмная работа": [
    "mow drink seal heat porridge feed breed sow water fill drink sleep",
    "heat porridge fence drink shift grain feed milk fill drink porridge sleep",
    "drink wood heat porridge pick sell kid shift fill drink porridge sleep",
    "drink heat grain porridge shift pump drink porridge rest sleep",
    "drink wood heat porridge shift drink grain porridge sleep",
    "heat porridge drink shift drink porridge rest sleep",
    "drink heat grain porridge shift drink porridge rest sleep"
  ]
};
function playWeek(b,week) {
  let s=b.initial(), steps=[], mornings=[];
  function play(id) {
    const action=b.menu(s).find(a=>a.id===id);
    const out=b.step(s,id);
    if(out.error) throw Error("Day "+s.day+" / "+id+" / "+out.error);
    steps.push({id,day:s.day,hour:s.hour,action:action.title,note:out.note,state:out.state});
    s=out.state;
  }
  for(const plan of week) {
    for(const id of plan.split(" ")) {
      if(id==="sleep" && s.hour<17) play("wait");
      play(id);
    }
    mornings.push(s);
  }
  return {steps,mornings,final:s};
}
if(typeof module!=="undefined") module.exports={Routes,playWeek};
