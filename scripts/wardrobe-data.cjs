// Read the actual runtime tables without invoking any game APIs.
const fs=require('node:fs'),path=require('node:path');
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('fengari');
module.exports=function(){
 const L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
 const source=fs.readFileSync(path.join(__dirname,'../PaladinTankKit/BisData.lua'),'utf8');
 const code='CATALOG={};assert(load('+JSON.stringify(source)+'))("PaladinTankKit",CATALOG)';
 if(lauxlib.luaL_dostring(L,to_luastring(code))!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tostring(L,-1)));
 function read(index){
  const type=lua.lua_type(L,index);
  if(type===lua.LUA_TNUMBER)return lua.lua_tonumber(L,index);
  if(type===lua.LUA_TSTRING)return to_jsstring(lua.lua_tostring(L,index));
  if(type===lua.LUA_TBOOLEAN)return lua.lua_toboolean(L,index);
  if(type!==lua.LUA_TTABLE)return undefined;
  const abs=lua.lua_absindex(L,index),out={};lua.lua_pushnil(L);
  while(lua.lua_next(L,abs)){const key=read(-2),value=read(-1);if(value!==undefined)out[key]=value;lua.lua_pop(L,1);}
  const keys=Object.keys(out);return keys.length&&keys.every((k,i)=>Object.hasOwn(out,String(i+1)))?keys.map((_,i)=>out[i+1]):out;
 }
 lua.lua_getglobal(L,to_luastring('CATALOG'));const result=read(-1);lua.lua_close(L);return result;
};
