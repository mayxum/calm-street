#include "lua.h"
#include "lualib.h"
#include "luacode.h"
#include <fstream>
#include <sstream>
#include <cstdio>
#include <cstdlib>
int main(int c,char**v){std::stringstream s;for(int i=1;i<c;i++){std::ifstream f(v[i],std::ios::binary);if(!f){printf("no %s\n",v[i]);return 2;}s<<f.rdbuf()<<"\n";}
std::string t=s.str();size_t n;char*b=luau_compile(t.data(),t.size(),nullptr,&n);lua_State*L=luaL_newstate();luaL_openlibs(L);luaL_sandbox(L);luaL_sandboxthread(L);
if(luau_load(L,"=t",b,n,0)||lua_pcall(L,0,0,0)){printf("ERROR %s\n",lua_tostring(L,-1));return 1;}return 0;}
