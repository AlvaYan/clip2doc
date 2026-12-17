const sharp=require('sharp'),fs=require('fs')
async function main(){
const w=960,h=508
const output=await sharp('demo/preview.png').extract({left:46,top:40,width:984,height:560}).resize(606).png().toBuffer()
let frames=[]
for(let i=0;i<3;i++){
const title=['Copy an answer','Save with one shortcut','Edit it in Pages'][i]
const sub=['Keep the heading, table, Python snippet and link together.','Clip2Doc picks a title and saves the file in your folder.','Open the saved RTF and change the text, table or code.'][i]
let svg=`<svg xmlns="http://www.w3.org/2000/svg" width="960" height="508"><rect width="960" height="508" fill="#112d32"/><g font-family="Helvetica Neue, sans-serif" fill="white"><text x="36" y="49" font-size="22" font-weight="bold">Clip2Doc</text><text x="36" y="145" fill="#8bdfc3" font-size="18">0${i+1} / 03</text>`
let y=190,line=''
for(const word of (title+' END').split(' ')){if((line+word).length>13||word=='END'){svg+=`<text x="36" y="${y}" font-size="30" font-weight="bold">${line}</text>`;y+=36;line=''}line+=word+' '}
y+=13;line=''
for(const word of (sub+' END').split(' ')){if((line+word).length>23||word=='END'){svg+=`<text x="36" y="${y}" font-size="19" fill="#d2e8e5">${line}</text>`;y+=26;line=''}line+=word+' '}
svg+=`<rect x="280" y="35" width="646" height="438" rx="18" fill="white"/><text x="309" y="74" fill="#246455" font-size="18" font-weight="bold">${['Clipboard  /  Markdown','Documents  /  Clippings','Choosing a baseline.rtf'][i]}</text>`
if(i===0)svg+=fs.readFileSync('demo/example.md','utf8').trim().split('\n').map((l,j)=>`<text x="309" y="${111+j*18}" fill="#183448" font-size="13" font-family="Menlo, monospace">${l}</text>`).join('')
if(i===1)svg+='<rect x="310" y="159" width="585" height="106" rx="14" fill="#dbf4ed"/><text x="335" y="201" font-weight="bold" font-size="21" fill="#116453">Saved to Clippings</text><text x="335" y="237" font-size="23" fill="#132e39">Choosing a baseline.rtf</text><text x="335" y="329" font-size="19" fill="#246455">Click the notification to open your document.</text>'
svg+=`<text x="36" y="439" font-size="20" fill="#8bdfc3" font-weight="bold">${['Command  C','Ctrl  Option  Cmd  V','Editable RTF'][i]}</text></g></svg>`
let frame=sharp(Buffer.from(svg));if(i===2)frame=frame.composite([{input:output,top:97,left:300}])
frames.push(await frame.ensureAlpha().raw().toBuffer())
}
await sharp(Buffer.concat(frames),{raw:{width:w,height:h*3,channels:4,pageHeight:h}}).gif({delay:[3000,2700,5500],loop:0}).toFile('demo/walkthrough.gif')
}main()
