package com.osama.masarefy
import android.app.*
import android.content.*
import android.util.Base64
import com.sun.net.httpserver.*
import org.json.*
import org.junit.*
import org.junit.runner.RunWith
import org.robolectric.*
import org.robolectric.annotation.Config
import java.net.InetSocketAddress
import java.util.concurrent.*
import javax.crypto.Cipher
import javax.crypto.spec.*
@RunWith(RobolectricTestRunner::class) @Config(sdk=[34], manifest=Config.NONE)
class WatchTest {
  val key="A".repeat(22); val topic="mas"+"a".repeat(21); val f=Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP
  val msgs=CopyOnWriteArrayList<String>()
  val conns=java.util.concurrent.atomic.AtomicInteger()
  fun add(id:String,dev:String,x:String){ val now=System.currentTimeMillis()
    val b=JSONObject().put("logs",JSONObject().put(id,JSONObject().put("id",id).put("t",now).put("d",dev).put("n","آيه").put("x",x)))
    val iv=ByteArray(12){msgs.size.toByte()}; val c=Cipher.getInstance("AES/GCM/NoPadding"); c.init(1,SecretKeySpec(Base64.decode(key,f),"AES"),GCMParameterSpec(128,iv))
    val m=JSONObject().put("app","masarefy").put("enc",1).put("iv",Base64.encodeToString(iv,f)).put("ct",Base64.encodeToString(c.doFinal(b.toString().toByteArray()),f))
    msgs.add(JSONObject().put("event","message").put("id","m"+msgs.size).put("message",m.toString()).toString()) }
  @Test fun go(){
    val s=HttpServer.create(InetSocketAddress(0),0); s.executor=Executors.newCachedThreadPool()
    s.createContext("/"){ h-> conns.incrementAndGet(); val q=h.requestURI.query; val since=q.substringAfter("since="); var i=if(since.startsWith("m")) since.drop(1).toInt()+1 else if(since=="all") 0 else msgs.size
      h.sendResponseHeaders(200,0); val o=h.responseBody
      try{ if(q.contains("poll=1")){ while(i<msgs.size) o.write((msgs[i++]+"\n").toByteArray()) } else while(true){ while(i<msgs.size) o.write((msgs[i++]+"\n").toByteArray()); o.write("{\"event\":\"keepalive\"}\n".toByteArray()); o.flush(); Thread.sleep(200) } }catch(e:Exception){}; h.close() }
    s.start(); Core.base="http://127.0.0.1:${s.address.port}/"
    val c=RuntimeEnvironment.getApplication(); val nm=c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    fun texts()=nm.activeNotifications.map{ it.notification.extras.getString("android.title")+" / "+it.notification.extras.get("android.text") }.filter{!it.startsWith("مصاريف البيت شغال")}
    Core.prefs(c).edit().putString("code","$topic.$key").putString("dev","me").putBoolean("on",true).commit()
    add("l_old","her","قديم")
    val svc=Robolectric.buildService(WatchService::class.java).create().startCommand(0,1)
    Thread.sleep(2500); println("seed: "+texts()); Assert.assertEquals(0,texts().size)
    Assert.assertFalse("ماسك المعالج وهو فاضي", org.robolectric.shadows.ShadowPowerManager.getLatestWakeLock().isHeld)
    val opened=conns.get(); Thread.sleep(6000); Assert.assertEquals("بيعيد الاتصال على الفاضي",opened,conns.get())
    add("l_1","her","➖ مصروف 250"); add("l_mine","me","بتاعي"); val t0=System.nanoTime()
    while(texts().isEmpty() && System.nanoTime()-t0<8e9) Thread.sleep(50)
    println("after ${(System.nanoTime()-t0)/1000000}ms: "+texts()); Thread.sleep(600); Assert.assertEquals(1,texts().size)
    add("l_1","her","➖ مصروف 250"); Thread.sleep(800); Assert.assertEquals(1,texts().size)
    Assert.assertFalse(org.robolectric.shadows.ShadowPowerManager.getLatestWakeLock().isHeld)
    svc.destroy(); Thread.sleep(500); add("l_2","her","وهو واقف"); Thread.sleep(800); Assert.assertEquals(1,texts().size)
    Core.poll(c); println("fallback: "+texts()); Assert.assertEquals(2,texts().size)
    println("threads: "+Thread.getAllStackTraces().keys.count{it.name=="masarefy-watch"})
  }
}
