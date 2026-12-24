const http=require('node:http'), fs=require('node:fs'), path=require('node:path');
const port=18791, url=`http://127.0.0.1:${port}/`;
const server=http.createServer((req,res)=>{
 const file=req.url==='/'?'index.html':req.url.slice(1).split('?')[0];
 const block=/^blocks\/[0-9a-f]{64}$/.test(file);
 if(!block&&!/^(index[.a-z-]*\.(html|js|png)|sw\.js|kit\/[a-z0-9_-]+\.(png|webp))$/.test(file)){res.writeHead(404);res.end();return}
 const p=path.join(__dirname,file);fs.stat(p,(err,s)=>{
 if(err){res.writeHead(404);res.end();return}
 res.writeHead(200,{'Content-Type':({'.html':'text/html; charset=utf-8','.js':'text/javascript','.png':'image/png','.webp':'image/webp'})[path.extname(file)]||'application/octet-stream','Content-Length':s.size,'Cache-Control':block?'public, max-age=31536000, immutable':'no-cache'});
 fs.createReadStream(p).on('error',()=>res.destroy()).pipe(res);
 });
});
server.on('error',e=>{console.error(e.message);process.exitCode=1});
server.listen(port,'127.0.0.1',()=>{console.log(`Legends of Nous Research: ${url}\nKeep this window open while playing. Ctrl+C stops the local server.`);if(process.platform==='win32'&&!process.argv.includes('--no-open'))require('node:child_process').spawn('explorer.exe',[url]);});
